require 'open3'
require 'set'

module RubyChangeReview
  Finding = Struct.new(:message, :include_deletions, :keyword_init => true)
  NODE = RubyVM::AbstractSyntaxTree::Node
  RUBY_PATHS = ['*.rb', '*.rake'].freeze
  ANNOTATIONS_PER_FILE = 2
  ANNOTATIONS_PER_RUN = 5

  module_function

  def changed_lines(diff)
    added = Set.new
    deletion_neighbors = Set.new
    line_number = nil
    diff.each_line do |line|
      if (hunk = line.match(/\A@@ -\d+(?:,\d+)? \+(\d+)(?:,(\d+))? @@/))
        line_number = hunk[1].to_i
        deletion_neighbors << line_number << line_number + 1 if hunk[2] == '0'
      elsif line_number && line.start_with?('+')
        added << line_number
        line_number += 1
      end
    end
    [added, deletion_neighbors]
  end

  def nodes(node, &block)
    return enum_for(__method__, node) unless block
    return unless node.is_a?(NODE)

    yield node
    node.children.each { |child| nodes(child, &block) }
  end

  def warnings(source, added, deletion_neighbors, checks:)
    changed = added | deletion_neighbors
    nodes(RubyVM::AbstractSyntaxTree.parse(source)).flat_map do |node|
      checks.filter_map do |check|
        finding = check.finding(node)
        next unless finding

        lines = finding.include_deletions ? changed : added
        line = (node.first_lineno..node.last_lineno).find { |number| lines.include?(number) }
        [line, finding.message] if line
      end
    end.uniq.sort
  end

  def git(*args)
    output, status = Open3.capture2('git', *args)
    abort 'Could not read the Git diff for Ruby review.' unless status.success?
    output
  end

  def review(base, head, checks:)
    return enum_for(__method__, base, head, :checks => checks) unless block_given?

    root = git('rev-parse', '--show-toplevel').chomp
    refs = [base, head].compact.map { |ref| git('-C', root, 'rev-parse', '--verify', '--end-of-options', "#{ref}^{commit}").strip }
    tracked = if refs.empty?
                git('-C', root, 'ls-files', '-z', '--', *RUBY_PATHS)
              else
                git('-C', root, 'diff', '--name-only', '-z', '--diff-filter=AM', '--no-renames', *refs, '--', *RUBY_PATHS)
              end
    untracked = head ? [] : git('-C', root, 'ls-files', '--others', '--exclude-standard', '-z', '--', *RUBY_PATHS).split("\0")
    (tracked.split("\0") | untracked).sort.each do |file|
      applicable = checks.select { |check| check.applies_to?(file) }
      next if applicable.empty?

      source = head ? git('-C', root, 'show', "#{refs.last}:#{file}") : worktree_source(root, file)
      next unless source

      lines = if refs.empty? || untracked.include?(file)
                [Set.new(1..source.lines.size), Set.new]
              else
                diff = git('-C', root, '--literal-pathspecs', 'diff', '--no-ext-diff', '--no-textconv', '--no-color', '--no-renames', '--unified=0', *refs, '--', file)
                changed_lines(diff)
              end
      warnings(source, *lines, :checks => applicable).each do |line, message|
        yield file, line, message
      end
    end
  end

  def worktree_source(root, file)
    path = File.join(root, file)
    File.read(path) if File.file?(path) && !File.symlink?(path)
  end

  def limited_annotations(findings)
    return enum_for(__method__, findings) unless block_given?

    per_file = Hash.new(0)
    total = 0
    findings.each do |file, line, message|
      next if per_file[file] >= ANNOTATIONS_PER_FILE

      per_file[file] += 1
      total += 1
      limits = []
      limits << "Per-file limit reached (#{ANNOTATIONS_PER_FILE} warnings)." if per_file[file] == ANNOTATIONS_PER_FILE
      limits << "Per-run limit reached (#{ANNOTATIONS_PER_RUN} warnings)." if total == ANNOTATIONS_PER_RUN
      message = [message, *limits, 'There may be more findings.'].join(' ') unless limits.empty?
      yield file, line, message
      break if total == ANNOTATIONS_PER_RUN
    end
  end

  def annotation_path(file)
    file.gsub('%', '%25').gsub("\r", '%0D').gsub("\n", '%0A').gsub(':', '%3A').gsub(',', '%2C')
  end
end

if $PROGRAM_NAME == __FILE__
  require_relative 'ruby_review/api_authorization'

  usage = <<~USAGE
    Usage: ruby #{$PROGRAM_NAME} [--last-commit | --all | BASE HEAD]

    With no arguments, review the working tree against HEAD, including staged,
    unstaged, and non-ignored untracked Ruby files. Use --last-commit to review
    HEAD against its first parent, or specify two revisions as in CI.
    Use --all to review every Ruby and Rake file in the working tree that
    a configured check applies to.
  USAGE
  revisions = case ARGV
              when [] then ['HEAD', nil]
              when ['--last-commit'] then ['HEAD^1', 'HEAD']
              when ['--all'] then [nil, nil]
              when ['-h'], ['--help']
                puts usage
                exit
              else
                abort usage unless ARGV.size == 2
                ARGV
              end

  # Each check selects paths with applies_to? and can report a Finding for an AST node.
  checks = [RubyChangeReview::ApiAuthorization]
  findings = RubyChangeReview.review(*revisions, :checks => checks)
  if ENV['GITHUB_ACTIONS'] == 'true'
    RubyChangeReview.limited_annotations(findings).each do |file, line, message|
      puts "::warning file=#{RubyChangeReview.annotation_path(file)},line=#{line},title=Ruby change review::#{message}"
    end
  else
    findings.each do |file, line, message|
      puts "#{file}:#{line}: #{message}"
    end
  end
end
