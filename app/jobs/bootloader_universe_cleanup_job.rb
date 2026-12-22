class BootloaderUniverseCleanupJob < ApplicationJob
  def perform(ownership)
    # Cleanup can run without a current user or taxonomy context.
    SmartProxy.unscoped.with_features('TFTP').order(:name).each do |proxy|
      next unless proxy.has_capability?(:TFTP, :bootloader_universe_boot_files)

      delete_from_proxy(proxy, ownership)
    end
  rescue StandardError => e
    Foreman::Logging.with_fields(operatingsystem_id: ownership[:foreman_id]) do
      Foreman::Logging.exception('Bootloader universe cleanup failed', e, logger: 'background', level: :error)
    end
    raise
  end

  private

  def delete_from_proxy(proxy, ownership)
    ProxyAPI::TFTP.new(url: proxy.url).delete_universe_boot_files(ownership)
  rescue StandardError => e
    Foreman::Logging.with_fields(operatingsystem_id: ownership[:foreman_id], smart_proxy_id: proxy.id) do
      Foreman::Logging.exception('Bootloader universe cleanup request failed', e, logger: 'background')
    end
  end
end
