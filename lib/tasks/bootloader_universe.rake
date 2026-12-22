namespace :bootloader_universe do
  desc 'Queue cleanup of managed bootloader universe files for an operating system release'
  task :cleanup, [:os_name, :release, :operatingsystem_id] => :'dynflow:client' do |_task, args|
    targetos = args[:os_name].to_s.downcase
    release = args[:release].to_s
    foreman_id = Integer(args[:operatingsystem_id].to_s, 10, exception: false)
    valid_path = [targetos, release].all? do |part|
      part != '.' && part != '..' && /\A[a-z0-9_.-]+\z/i.match?(part)
    end

    unless valid_path && foreman_id&.positive? && args.extras.empty?
      abort "Usage: foreman-rake 'bootloader_universe:cleanup[os_name,release,operatingsystem_id]'"
    end

    job = BootloaderUniverseCleanupJob.perform_later(targetos: targetos, release: release, foreman_id: foreman_id)
    abort 'Failed to enqueue bootloader universe cleanup' unless job

    puts "Queued bootloader universe cleanup (job #{job.job_id})"
  end
end
