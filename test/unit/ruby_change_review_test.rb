require 'minitest/autorun'
require 'fileutils'
require 'tmpdir'
require_relative '../../script/lint/review_ruby_changes'
require_relative '../../script/lint/ruby_review/api_authorization'

class RubyChangeReviewTest < Minitest::Test
  AUTHORIZATION = RubyChangeReview::ApiAuthorization

  module ExampleCheck
    def self.finding(node)
      return unless node.type == :STR && node.children.first == 'example'

      RubyChangeReview::Finding.new(:message => 'Example warning')
    end
  end

  def test_flags_only_authorization_code_touched_by_the_diff
    source = <<~RUBY
      def resource_scope
        lookup_scope
      end

      def show
        # Record.unscoped
        'Record.unscoped'
        Record.authorized(:view_records).find(params[:id])
        Record.find_by(
          :id => params[:id])
        Record.unscoped
        Record.find(params[:id])
      end
    RUBY

    warnings = RubyChangeReview.warnings(source, Set[2, 6, 7, 8, 10, 11], Set.new, :checks => [AUTHORIZATION])

    assert_equal [2, 10, 11], warnings.map(&:first)
    assert_match(/resource_scope/, warnings[0].last)
    assert_match(/Direct lookup/, warnings[1].last)
    assert_match(/Unscoped lookup/, warnings[2].last)
  end

  def test_flags_deletions_from_overrides_without_flagging_nearby_unchanged_calls
    source = <<~RUBY
      def find_resource
        record
      end
      Record.unscoped
    RUBY

    warnings = RubyChangeReview.warnings(source, Set.new, Set[3, 4], :checks => [AUTHORIZATION])

    assert_equal [3], warnings.map(&:first)
    assert_match(/find_resource/, warnings.first.last)
  end

  def test_maps_zero_context_hunks_to_lines_in_the_head_commit
    diff = <<~DIFF
      --- a/example.rb
      +++ b/example.rb
      @@ -4 +3,0 @@
      -removed line
      @@ -12 +11,2 @@
      -old line
      +new line
      +new second line
    DIFF

    assert_equal [Set[11, 12], Set[3, 4]], RubyChangeReview.changed_lines(diff)
  end

  def test_combines_findings_from_independent_checks
    source = "Record.unscoped\n'example'\n"
    warnings = RubyChangeReview.warnings(source, Set[1, 2], Set.new, :checks => [AUTHORIZATION, ExampleCheck])

    assert_equal [1, 2], warnings.map(&:first)
    assert_match(/Unscoped lookup/, warnings[0].last)
    assert_equal 'Example warning', warnings[1].last
  end

  def test_authorization_check_selects_api_controllers_and_concerns
    assert AUTHORIZATION.applies_to?('app/controllers/api/v2/example_controller.rb')
    assert AUTHORIZATION.applies_to?('app/controllers/concerns/api/v2/example.rb')
    refute AUTHORIZATION.applies_to?('app/controllers/example_controller.rb')
  end

  def test_limits_annotations_per_file_and_per_run
    locations = [['a.rb', 1], ['a.rb', 2], ['a.rb', 3], ['b.rb', 1], ['b.rb', 2], ['c.rb', 1], ['d.rb', 1]]
    findings = locations.map { |file, line| [file, line, 'Check this scope.'] }

    annotations = RubyChangeReview.limited_annotations(findings).to_a

    assert_equal locations.values_at(0, 1, 3, 4, 5), annotations.map { |file, line, _| [file, line] }
    assert_equal 'Check this scope.', annotations.first.last
    assert_equal 'Check this scope. Per-file limit reached (2 warnings). There may be more findings.', annotations[1].last
    assert_equal 'Check this scope. Per-file limit reached (2 warnings). There may be more findings.', annotations[3].last
    assert_equal 'Check this scope. Per-run limit reached (5 warnings). There may be more findings.', annotations.last.last
  end

  def test_reports_both_limits_when_the_same_annotation_reaches_them
    files = ['a.rb', 'a.rb', 'b.rb', 'c.rb', 'c.rb']
    findings = files.each_with_index.map { |file, index| [file, index + 1, 'Check this scope.'] }

    annotations = RubyChangeReview.limited_annotations(findings).to_a

    assert_equal 5, annotations.size
    assert_equal 'Check this scope. Per-file limit reached (2 warnings). Per-run limit reached (5 warnings). There may be more findings.', annotations.last.last
  end

  def test_cli_uses_the_same_checks_for_worktree_and_commit_diffs
    Dir.mktmpdir do |root|
      run_command(root, 'git', 'init', '-q')
      api = 'app/controllers/api'
      FileUtils.mkdir_p(File.join(root, api))
      File.write(File.join(root, '.gitignore'), "ignored.rb\n")
      ['staged.rb', 'unstaged.rake'].each do |name|
        File.write(File.join(root, api, name), "ExampleRecord.all\n")
      end
      File.write(File.join(root, api, 'unchanged.rb'), "ExampleRecord.unscoped\n")
      commit_fixture(root, 'Baseline')

      ['staged.rb', 'unstaged.rake', 'untracked.rb', 'ignored.rb'].each do |name|
        File.write(File.join(root, api, name), "ExampleRecord.unscoped\n")
      end
      run_command(root, 'git', 'add', "#{api}/staged.rb")

      script = File.expand_path('../../script/lint/review_ruby_changes.rb', __dir__)
      local = run_command(File.join(root, api), RbConfig.ruby, script)
      assert_equal ["#{api}/staged.rb", "#{api}/unstaged.rake", "#{api}/untracked.rb"], local.lines.map { |line| line.split(':').first }
      full = run_command(root, RbConfig.ruby, script, '--all')
      assert_equal ["#{api}/staged.rb", "#{api}/unchanged.rb", "#{api}/unstaged.rake", "#{api}/untracked.rb"], full.lines.map { |line| line.split(':').first }

      commit_fixture(root, 'Changes')
      assert_equal local, run_command(root, RbConfig.ruby, script, '--last-commit')
      assert_equal local, run_command(root, RbConfig.ruby, script, 'HEAD^1', 'HEAD')
      ci = run_command(root, RbConfig.ruby, script, 'HEAD^1', 'HEAD', :github_actions => 'true')
      assert_equal 3, ci.lines.count { |line| line.start_with?('::warning file=') }
      assert_includes ci, "::warning file=#{api}/unstaged.rake,line=1,"
      assert_empty run_command(root, RbConfig.ruby, script)
      assert_equal full, run_command(root, RbConfig.ruby, script, '--all')
    end
  end

  private

  def commit_fixture(root, message)
    run_command(root, 'git', 'add', '.')
    run_command(root, 'git', '-c', 'user.name=Test', '-c', 'user.email=test@example.test', '-c', 'commit.gpgSign=false',
      'commit', '-qm', message)
  end

  def run_command(root, *args, github_actions: nil)
    output, status = Open3.capture2e({ 'GITHUB_ACTIONS' => github_actions }, *args, :chdir => root)
    assert status.success?, output
    output
  end
end
