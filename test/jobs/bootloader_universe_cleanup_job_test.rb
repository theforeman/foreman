require 'test_helper'

class BootloaderUniverseCleanupJobTest < ActiveJob::TestCase
  let(:ownership) { { targetos: 'debian', release: '12', foreman_id: 123 } }

  test 'removes the operating system release from capable TFTP proxies without a current user' do
    smart_proxy_features(:two_tftp).update!(capabilities: ['bootloader_universe_boot_files'])
    SmartProxyFeature.create!(smart_proxy: smart_proxies(:one), feature: features(:tftp))
    api = mock('capable TFTP API')
    ProxyAPI::TFTP.expects(:new).with(url: smart_proxies(:two).url).returns(api)
    api.expects(:delete_universe_boot_files).with(ownership).returns(true)

    User.current = nil
    BootloaderUniverseCleanupJob.perform_now(ownership)
  end

  test 'logs and propagates a failure to look up TFTP proxies' do
    error = ActiveRecord::ConnectionNotEstablished.new('Database unavailable')
    SmartProxy.expects(:unscoped).raises(error)
    Foreman::Logging.expects(:exception).with do |message, exception, options|
      message == 'Bootloader universe cleanup failed' && exception == error &&
        options == { logger: 'background', level: :error } && ::Logging.ndc.peek == { operatingsystem_id: 123 }
    end

    assert_raises(ActiveRecord::ConnectionNotEstablished) do
      BootloaderUniverseCleanupJob.perform_now(ownership)
    end
  end

  test 'logs a timed-out cleanup request and continues on other proxies' do
    timed_out_proxy = mock('unreachable TFTP proxy')
    timed_out_proxy.stubs(id: 42, url: 'https://unreachable.example.test', name: 'unreachable proxy')
    timed_out_proxy.expects(:has_capability?).with(:TFTP, :bootloader_universe_boot_files).returns(true)
    reachable_proxy = mock('reachable TFTP proxy')
    reachable_proxy.stubs(url: 'https://reachable.example.test', name: 'reachable proxy')
    reachable_proxy.expects(:has_capability?).with(:TFTP, :bootloader_universe_boot_files).returns(true)
    tftp_proxies = mock('unscoped TFTP proxies')
    SmartProxy.expects(:unscoped).returns(tftp_proxies)
    tftp_proxies.expects(:with_features).with('TFTP').returns(tftp_proxies)
    tftp_proxies.expects(:order).with(:name).returns([timed_out_proxy, reachable_proxy])

    error = RestClient::Exceptions::ReadTimeout.new
    timed_out_api = mock('timed-out TFTP API')
    timed_out_api.expects(:delete_universe_boot_files).with(ownership).once.raises(error)
    ProxyAPI::TFTP.expects(:new).with(url: timed_out_proxy.url).returns(timed_out_api)
    reachable_api = mock('reachable TFTP API')
    reachable_api.expects(:delete_universe_boot_files).with(ownership).returns(true)
    ProxyAPI::TFTP.expects(:new).with(url: reachable_proxy.url).returns(reachable_api)
    Foreman::Logging.expects(:exception).with do |message, exception, options|
      message == 'Bootloader universe cleanup request failed' && exception == error &&
        options == { logger: 'background' } && ::Logging.ndc.peek == { operatingsystem_id: 123, smart_proxy_id: 42 }
    end

    BootloaderUniverseCleanupJob.perform_now(ownership)
  end
end
