require 'test_helper'
require 'rake'

class BootloaderUniverseCleanupTaskTest < ActiveSupport::TestCase
  include ActiveJob::TestHelper

  setup do
    Rake.application.rake_require 'tasks/bootloader_universe'
    Rake::Task.define_task(:'dynflow:client')
    @task = Rake::Task['bootloader_universe:cleanup']
    @task.reenable
  end

  test 'queues managed cleanup using the original operating system identity' do
    ownership = { targetos: 'debian', release: '12', foreman_id: 123 }

    assert_enqueued_with(job: BootloaderUniverseCleanupJob, args: [ownership]) do
      assert_output(/Queued bootloader universe cleanup/) { @task.invoke('Debian', '12', '123') }
    end
  end

  test 'rejects a missing operating system ID' do
    assert_no_enqueued_jobs do
      assert_output(nil, /Usage: foreman-rake/) do
        assert_raises(SystemExit) { @task.invoke('Debian', '12') }
      end
    end
  end

  test 'rejects an invalid release path' do
    assert_no_enqueued_jobs do
      assert_output(nil, /Usage: foreman-rake/) do
        assert_raises(SystemExit) { @task.invoke('Debian', '..', '123') }
      end
    end
  end

  test 'reports a failure to enqueue cleanup' do
    BootloaderUniverseCleanupJob.expects(:perform_later).returns(false)

    assert_output('', /Failed to enqueue bootloader universe cleanup/) do
      assert_raises(SystemExit) { @task.invoke('Debian', '12', '123') }
    end
  end
end
