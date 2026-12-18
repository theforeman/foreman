require 'test_helper'
require 'fileutils'
require 'open3'
require 'tmpdir'

class ForemanWorkerTest < ActiveSupport::TestCase
  SCRIPT = Rails.root.join('script/foreman-worker').to_s
  SERVICE = Rails.root.join('extras/systemd/dynflow-sidekiq@.service').to_s

  test 'systemd service uses the packaged worker entry point' do
    assert_includes File.read(SERVICE), 'ExecStart=/usr/libexec/foreman/foreman-worker %i'
  end

  test 'starts the requested worker with the expected configuration' do
    output, status = run_worker('worker-hosts-queue', 'RAILS_ENV' => nil)

    assert status.success?, output
    assert_equal <<~OUTPUT, output
      -e
      production
      -r
      /usr/share/foreman/extras/dynflow-sidekiq.rb
      -C
      /etc/foreman/dynflow/worker-hosts-queue.yml
    OUTPUT
  end

  test 'passes through the configured Rails environment' do
    output, status = run_worker('worker', 'RAILS_ENV' => 'development')

    assert status.success?, output
    assert_includes output, "-e\ndevelopment\n"
  end

  test 'rejects an unsafe worker instance' do
    output, status = Open3.capture2e(SCRIPT, '../worker')

    assert_equal 64, status.exitstatus
    assert_equal "Invalid worker instance: ../worker\n", output
  end

  test 'requires exactly one worker instance' do
    output, status = Open3.capture2e(SCRIPT)

    assert_equal 64, status.exitstatus
    assert_match(/Usage: .*foreman-worker INSTANCE/, output)
  end

  test 'prefers the instance configuration over the shared file' do
    assert_config('worker-hosts-queue', %w[dynflow/worker-hosts-queue.yml dynflow.yml], 'dynflow/worker-hosts-queue.yml', '', '')
  end

  test 'uses the current queues and concurrency with the shared configuration' do
    {
      'worker' => ['default,remote_execution', '10'],
      'orchestrator' => ['dynflow_orchestrator', '1'],
      'worker-hosts-queue' => ['hosts_queue', '5'],
      'custom' => ['custom', '10'],
    }.each do |instance, (queues, concurrency)|
      assert_config(instance, ['dynflow.yml'], 'dynflow.yml', queues, concurrency)
    end
  end

  test 'honors explicit overrides with the shared configuration' do
    assert_config('worker-hosts-queue', ['dynflow.yml'], 'dynflow.yml', 'custom@3', '4',
      'FOREMAN_DYNFLOW_QUEUES' => 'custom@3', 'FOREMAN_DYNFLOW_CONCURRENCY' => '4')
  end

  test 'uses the shared defaults when the overrides are blank' do
    assert_config('worker-hosts-queue', ['dynflow.yml'], 'dynflow.yml', 'hosts_queue', '5',
      'FOREMAN_DYNFLOW_QUEUES' => ' ', 'FOREMAN_DYNFLOW_CONCURRENCY' => ' ')
  end

  test 'keeps the existing configuration path when neither file is present' do
    assert_config('worker-hosts-queue', [], 'dynflow/worker-hosts-queue.yml', '', '')
  end

  private

  def assert_config(instance, files, config, queues, concurrency, overrides = {})
    Dir.mktmpdir do |directory|
      config_dir = File.join(directory, 'config')
      FileUtils.mkdir_p(File.join(config_dir, 'dynflow'))
      files.each { |file| File.write(File.join(config_dir, file), "---\n") }

      # Use isolated paths without making the installed wrapper configurable.
      wrapper = File.join(directory, 'foreman-worker')
      File.write(wrapper, File.read(SCRIPT).gsub('/etc/foreman/', "#{config_dir}/"))
      File.chmod(0o755, wrapper)

      sidekiq = File.join(directory, 'sidekiq')
      File.write(sidekiq, <<~'SH')
        #!/bin/sh
        printf '%s\n' "$6" "${FOREMAN_DYNFLOW_QUEUES:-}" "${FOREMAN_DYNFLOW_CONCURRENCY:-}"
      SH
      File.chmod(0o755, sidekiq)

      environment = {
        'PATH' => [directory, ENV.fetch('PATH')].join(File::PATH_SEPARATOR),
        'FOREMAN_DYNFLOW_QUEUES' => nil,
        'FOREMAN_DYNFLOW_CONCURRENCY' => nil,
      }
      output, status = Open3.capture2e(environment.merge(overrides), wrapper, instance)
      assert status.success?, output
      assert_equal [File.join(config_dir, config), queues, concurrency].join("\n") + "\n", output
    end
  end

  def run_worker(instance, environment = {})
    Dir.mktmpdir do |directory|
      sidekiq = File.join(directory, 'sidekiq')
      File.write(sidekiq, "#!/bin/sh\nprintf '%s\\n' \"\$@\"\n")
      File.chmod(0o755, sidekiq)

      path = [directory, ENV.fetch('PATH')].join(File::PATH_SEPARATOR)
      Open3.capture2e({'PATH' => path}.merge(environment), SCRIPT, instance)
    end
  end
end
