require 'test_helper'

class Foreman::BootloaderUniverse::DownloadTest < ActiveSupport::TestCase
  setup do
    User.current = users(:admin)
    @architecture = Architecture.new(name: 'x86_64')
    @os = Redhat.new(name: 'Redhat', major: '9', minor: '6')
  end

  test 'redhat extracts bootloader, kernel, and initramdisk from boot ISO into the proxy universe directory' do
    request = @os.bootloader_universe_requests(source_prefix: 'https://mirror.example.test/rhel/9.6/', architecture: @architecture).sole.fetch(:extract)
    directory = 'bootloader-universe/pxegrub2/redhat/9.6/x86_64'

    assert_equal 'https://mirror.example.test/rhel/9.6/images/boot.iso', request[:source]
    assert_equal 'iso', request[:type]
    assert_equal "#{directory}/boot.iso", request[:destination]
    assert_equal 'EFI/BOOT/grubx64.efi', request[:files]["#{directory}/grubx64.efi"]
    assert_equal 'EFI/BOOT/BOOTX64.EFI', request[:files]["#{directory}/shimx64.efi"]
    assert_equal 'images/pxeboot/vmlinuz', request[:files]["#{directory}/vmlinuz"]
    assert_equal 'images/pxeboot/initrd.img', request[:files]["#{directory}/initrd.img"]
    assert_equal 4, request[:files].size
    assert_equal "#{directory}/grubx64.efi", request[:symlinks]["#{directory}/boot.efi"]
  end

  test 'debian uses its release name for the archive and its version for the universe directory' do
    os = Debian.new(name: 'Debian', major: '12', release_name: 'bookworm')
    request = os.bootloader_universe_requests(source_prefix: 'https://deb.example.test/debian', architecture: @architecture).sole.fetch(:extract)

    assert_equal 'https://deb.example.test/debian/dists/bookworm/main/installer-amd64/current/images/netboot/netboot.tar.gz', request[:source]
    assert_equal 'bootloader-universe/pxegrub2/debian/12/x86_64/netboot.tar.gz', request[:destination]
    assert_equal 'tgz', request[:type]
    assert_equal 'amd64', os.bootloader_source_architecture(@architecture)
    directory = 'bootloader-universe/pxegrub2/debian/12/x86_64'
    assert_equal 'debian-installer/amd64/bootnetx64.efi', request[:files]["#{directory}/shimx64.efi"]
    assert_equal "#{directory}/shimx64.efi", request[:symlinks]["#{directory}/boot-sb.efi"]
  end

  test 'ubuntu uses a versioned boot path for its archive and ISO' do
    os = Debian.new(name: 'Ubuntu', major: '26', minor: '04')
    requests = os.bootloader_universe_requests(source_prefix: 'https://releases.ubuntu.com/26.04/', architecture: @architecture)

    assert_equal 'https://releases.ubuntu.com/26.04/ubuntu-26.04-netboot-amd64.tar.gz', requests.first.fetch(:extract).fetch(:source)
    assert_equal 'https://releases.ubuntu.com/26.04/ubuntu-26.04-live-server-amd64.iso', requests.second.fetch(:source)
    assert_equal 'bootloader-universe/pxegrub2/ubuntu/26.04/x86_64/boot.iso', requests.second.fetch(:destination)
  end

  test 'adds ownership metadata to extracted archives and Foreman ID to standalone ISO downloads' do
    os = Debian.new(name: 'Ubuntu', major: '26', minor: '04', id: 123)
    source = mock('source')
    source.stubs(prefix_for: 'https://releases.ubuntu.com/26.04/')
    service = Foreman::BootloaderUniverse::Download.new(operatingsystem: os, source: source)

    requests = service.send(:universe_requests_for, source, @architecture)
    ownership = { targetos: 'ubuntu', release: '26.04', arch: 'x86_64', foreman_id: 123 }

    assert_equal ownership, requests.first.dig(:extract, :universe)
    assert_equal(123, requests.second[:foreman_id])
    assert_not requests.second.key?(:universe)
  end

  test 'ubuntu releases without netboot archives are not managed by the universe' do
    os = Debian.new(name: 'Ubuntu', major: '24', minor: '04', release_name: 'noble')
    proxy = mock('proxy')
    proxy.stubs(:has_feature?).with('TFTP').returns(true)
    proxy.stubs(:has_capability?).returns(true)

    assert_empty os.bootloader_universe_archive_types
    assert_empty os.bootloader_universe_requests(source_prefix: 'https://releases.ubuntu.com', architecture: @architecture)
    assert_nil os.bootloader_universe_boot_files(@architecture)
    assert_not Foreman::BootloaderUniverse::Download.universe_capable?(proxy, os)
  end

  test 'proxy archive capabilities match the operating system recipe' do
    proxy = mock('proxy')
    proxy.stubs(:has_feature?).with('TFTP').returns(true)
    proxy.stubs(:has_capability?).with(:TFTP, :bootloader_universe).returns(true)
    proxy.stubs(:has_capability?).with(:TFTP, :bootloader_archive_tgz).returns(true)
    proxy.stubs(:has_capability?).with(:TFTP, :bootloader_archive_iso).returns(false)
    debian = Debian.new(name: 'Debian', major: '12', release_name: 'bookworm')
    ubuntu = Debian.new(name: 'Ubuntu', major: '25.10')

    assert_equal [:tgz], debian.bootloader_universe_archive_types
    assert_equal [:tgz, :iso], ubuntu.bootloader_universe_archive_types
    assert_equal [:iso], @os.bootloader_universe_archive_types
    assert Foreman::BootloaderUniverse::Download.universe_capable?(proxy, debian)
    assert_not Foreman::BootloaderUniverse::Download.universe_capable?(proxy, @os)
    assert_not Foreman::BootloaderUniverse::Download.universe_capable?(proxy, ubuntu)

    proxy.stubs(:has_capability?).with(:TFTP, :bootloader_archive_iso).returns(true)
    assert Foreman::BootloaderUniverse::Download.universe_capable?(proxy, ubuntu)
    assert Foreman::BootloaderUniverse::Download.universe_capable?(proxy, @os)
  end

  test 'Red Hat extracts arm64 boot files using the aa64 EFI filenames' do
    architecture = Architecture.new(name: 'aarch64')
    request = @os.bootloader_universe_requests(source_prefix: 'https://mirror.example.test/rhel/9.6/', architecture: architecture).sole.fetch(:extract)
    directory = 'bootloader-universe/pxegrub2/redhat/9.6/aarch64'

    assert_equal 'EFI/BOOT/grubaa64.efi', request[:files]["#{directory}/grubaa64.efi"]
    assert_equal 'EFI/BOOT/BOOTAA64.EFI', request[:files]["#{directory}/shimaa64.efi"]
    assert_equal 'images/pxeboot/vmlinuz', request[:files]["#{directory}/vmlinuz"]
    assert_equal 'images/pxeboot/initrd.img', request[:files]["#{directory}/initrd.img"]
  end

  test 'Debian arm64 uses arm64 archive paths and aa64 EFI filenames' do
    os = Debian.new(name: 'Debian', major: '12', release_name: 'bookworm')
    architecture = Architecture.new(name: 'aarch64')
    request = os.bootloader_universe_requests(source_prefix: 'https://deb.example.test/debian', architecture: architecture).sole.fetch(:extract)
    directory = 'bootloader-universe/pxegrub2/debian/12/aarch64'

    assert_equal 'https://deb.example.test/debian/dists/bookworm/main/installer-arm64/current/images/netboot/netboot.tar.gz', request[:source]
    assert_equal 'arm64', os.bootloader_source_architecture(architecture)
    assert_equal 'debian-installer/arm64/bootnetaa64.efi', request[:files]["#{directory}/shimaa64.efi"]
    assert_equal 'debian-installer/arm64/grubaa64.efi', request[:files]["#{directory}/grubaa64.efi"]
  end

  test 'Ubuntu arm64 uses arm64 source archives and EFI filenames' do
    os = Debian.new(name: 'Ubuntu', major: '26', minor: '04')
    architecture = Architecture.new(name: 'aarch64')
    requests = os.bootloader_universe_requests(source_prefix: 'https://cdimage.ubuntu.com/releases/26.04/release/', architecture: architecture)
    directory = 'bootloader-universe/pxegrub2/ubuntu/26.04/aarch64'

    assert_equal 'https://cdimage.ubuntu.com/releases/26.04/release/ubuntu-26.04-netboot-arm64.tar.gz', requests.first.dig(:extract, :source)
    assert_equal "#{directory}/grubaa64.efi", requests.first.dig(:extract, :files).key('arm64/grubaa64.efi')
    assert_equal 'https://cdimage.ubuntu.com/releases/26.04/release/ubuntu-26.04-live-server-arm64.iso', requests.second[:source]
  end

  test 'unsupported architectures have no universe recipe' do
    assert_empty @os.bootloader_universe_requests(source_prefix: 'https://mirror.example.test', architecture: Architecture.new(name: 'ppc64le'))
  end

  test 'medium source uses the supported operating system architectures' do
    relation = mock('architecture relation')
    assert_equal %w[x86_64 aarch64], Operatingsystem::UNIVERSE_ARCHITECTURES
    architectures = Operatingsystem::UNIVERSE_ARCHITECTURES.map { |name| Architecture.new(name: name) }
    @os.expects(:architectures).returns(relation)
    relation.expects(:where).with(name: Operatingsystem::UNIVERSE_ARCHITECTURES).returns(architectures)

    assert_equal architectures, Foreman::BootloaderUniverse::Download::MediumSource.new(@os, nil).architectures
  end

  test 'medium source uses BootPath and expands the OS version and source architecture' do
    os = Debian.new(name: 'Debian', major: '12', release_name: 'bookworm')
    os.save!
    architecture = architectures(:x86_64)
    os.architectures << architecture
    medium = FactoryBot.create(:medium, path: 'https://deb.example.test/debian/$arch', boot_path: 'https://boot.example.test/$version/$arch')
    os.media << medium

    source = Foreman::BootloaderUniverse::Download::MediumSource.resolve(os, medium.id)
    assert_equal 'https://boot.example.test/12/amd64', source.prefix_for(architecture)
  end

  test 'medium source rejects an unassociated medium' do
    medium = FactoryBot.create(:medium)
    assert_raises(Foreman::BootloaderUniverse::Download::InvalidRequest) do
      Foreman::BootloaderUniverse::Download::MediumSource.resolve(@os, medium.id)
    end
  end

  test 'dispatches universe requests only to selected capable proxies' do
    @os.id = 123
    service = service_with_source
    proxy = mock('proxy')
    proxy.stubs(id: 42, url: 'https://proxy.example.test')
    service.stubs(:selected_proxies).returns([proxy])
    Foreman::BootloaderUniverse::Download.stubs(:universe_capable?).returns(true)
    ProxyAPI::TFTP.any_instance.expects(:fetch_and_process_json).with do |request|
      request.dig(:extract, :source) == 'https://mirror.example.test/images/boot.iso' &&
        request.dig(:extract, :universe) == {
          targetos: 'redhat', release: '9.6', arch: 'x86_64', foreman_id: 123
        }
    end.returns(true)

    result = service.call
    assert_equal [{ smart_proxy_id: 42, architecture: 'x86_64', mode: 'universe', accepted: true, request_count: 1 }], result[:results]
  end

  test 'falls back to legacy kernel and initramdisk requests for an older selected proxy' do
    service = service_with_source(prefix: 'http://mirror.example.test')
    proxy = mock('proxy')
    proxy.stubs(id: 43, url: 'https://old-proxy.example.test')
    service.stubs(:selected_proxies).returns([proxy])
    Foreman::BootloaderUniverse::Download.stubs(:universe_capable?).returns(false)
    @os.stubs(:pxe_files).returns([{ 'boot/kernel' => 'https://mirror.example.test/vmlinuz' }, { 'boot/initrd' => 'https://mirror.example.test/initrd.img' }])
    Net::HTTP.expects(:start).never
    ProxyAPI::TFTP.any_instance.expects(:fetch_boot_file).twice.returns(true)
    ProxyAPI::TFTP.any_instance.expects(:fetch_and_process_json).never

    result = service.call
    assert_equal 'legacy', result[:results].sole[:mode]
    assert_equal 2, result[:results].sole[:request_count]
  end

  test 'warns on a missing HTTP boot archive and still sends the proxy request' do
    service = service_with_source(prefix: 'http://mirror.example.test')
    proxy = mock('proxy')
    proxy.stubs(id: 42, url: 'https://proxy.example.test')
    service.stubs(:selected_proxies).returns([proxy])
    Foreman::BootloaderUniverse::Download.stubs(:universe_capable?).returns(true)
    stub_request(:head, 'http://mirror.example.test/images/boot.iso').to_return(status: 404)
    ProxyAPI::TFTP.any_instance.expects(:fetch_and_process_json).once.returns(true)

    result = service.call

    assert_equal ['Boot file not available, download will fail: http://mirror.example.test/images/boot.iso'], result[:warnings]
    assert result[:results].sole[:accepted]
    assert_requested(:head, 'http://mirror.example.test/images/boot.iso')
  end

  test 'warns on a missing legacy source when universe and legacy proxies are selected' do
    service = service_with_source(prefix: 'http://mirror.example.test')
    universe_proxy = mock('universe proxy')
    universe_proxy.stubs(id: 42, url: 'https://universe-proxy.example.test')
    legacy_proxy = mock('legacy proxy')
    legacy_proxy.stubs(id: 43, url: 'https://legacy-proxy.example.test')
    service.stubs(:selected_proxies).returns([universe_proxy, legacy_proxy])
    Foreman::BootloaderUniverse::Download.stubs(:universe_capable?).with(universe_proxy, @os).returns(true)
    Foreman::BootloaderUniverse::Download.stubs(:universe_capable?).with(legacy_proxy, @os).returns(false)
    @os.stubs(:pxe_files).returns([
                                    { 'boot/kernel' => 'http://mirror.example.test/vmlinuz' },
                                    { 'boot/initrd' => 'http://mirror.example.test/initrd.img' },
                                  ])
    stub_request(:head, 'http://mirror.example.test/images/boot.iso').to_return(status: 200)
    stub_request(:head, 'http://mirror.example.test/vmlinuz').to_return(status: 404)
    stub_request(:head, 'http://mirror.example.test/initrd.img').to_return(status: 200)
    ProxyAPI::TFTP.any_instance.expects(:fetch_and_process_json).once.returns(true)
    ProxyAPI::TFTP.any_instance.expects(:fetch_boot_file).twice.returns(true)

    result = service.call

    assert_equal ['Boot file not available, download will fail: http://mirror.example.test/vmlinuz'], result[:warnings]
    assert_requested(:head, 'http://mirror.example.test/vmlinuz')
  end

  test 'follows at most two HTTP redirects when checking source availability' do
    service = service_with_source(prefix: 'http://mirror.example.test')
    proxy = mock('proxy')
    proxy.stubs(id: 42, url: 'https://proxy.example.test')
    service.stubs(:selected_proxies).returns([proxy])
    Foreman::BootloaderUniverse::Download.stubs(:universe_capable?).returns(true)
    stub_request(:head, 'http://mirror.example.test/images/boot.iso').to_return(status: 302, headers: { 'Location' => 'https://cdn.example.test/redirected.iso' })
    stub_request(:head, 'https://cdn.example.test/redirected.iso').to_return(status: 302, headers: { 'Location' => 'https://cdn.example.test/final.iso' })
    stub_request(:head, 'https://cdn.example.test/final.iso').to_return(status: 302, headers: { 'Location' => 'https://cdn.example.test/too-many-redirects.iso' })
    stub_request(:head, 'https://cdn.example.test/too-many-redirects.iso').to_return(status: 200)
    ProxyAPI::TFTP.any_instance.expects(:fetch_and_process_json).once.returns(true)

    result = service.call

    assert_equal ['Boot file not available, download will fail: http://mirror.example.test/images/boot.iso'], result[:warnings]
    assert_requested(:head, 'http://mirror.example.test/images/boot.iso')
    assert_requested(:head, 'https://cdn.example.test/redirected.iso')
    assert_requested(:head, 'https://cdn.example.test/final.iso')
    assert_not_requested(:head, 'https://cdn.example.test/too-many-redirects.iso')
  end

  test 'does not check HTTPS boot archives' do
    service = service_with_source
    proxy = mock('proxy')
    proxy.stubs(id: 42, url: 'https://proxy.example.test')
    service.stubs(:selected_proxies).returns([proxy])
    Foreman::BootloaderUniverse::Download.stubs(:universe_capable?).returns(true)
    Net::HTTP.expects(:start).never
    ProxyAPI::TFTP.any_instance.expects(:fetch_and_process_json).once.returns(true)

    assert_empty service.call[:warnings]
  end

  test 'does not check FTP boot archives' do
    service = service_with_source(prefix: 'ftp://mirror.example.test')
    proxy = mock('proxy')
    proxy.stubs(id: 42, url: 'https://proxy.example.test')
    service.stubs(:selected_proxies).returns([proxy])
    Foreman::BootloaderUniverse::Download.stubs(:universe_capable?).returns(true)
    Net::HTTP.expects(:start).never
    ProxyAPI::TFTP.any_instance.expects(:fetch_and_process_json).once.returns(true)

    assert_empty service.call[:warnings]
  end

  test 'checks the Ubuntu ISO URL as well as its archive URL' do
    @os = Debian.new(name: 'Ubuntu', major: '26.04', release_name: 'resolute')
    service = service_with_source(prefix: 'http://mirror.example.test/26.04')
    proxy = mock('proxy')
    proxy.stubs(id: 42, url: 'https://proxy.example.test')
    service.stubs(:selected_proxies).returns([proxy])
    Foreman::BootloaderUniverse::Download.stubs(:universe_capable?).returns(true)
    archive = 'http://mirror.example.test/26.04/ubuntu-26.04-netboot-amd64.tar.gz'
    iso = 'http://mirror.example.test/26.04/ubuntu-26.04-live-server-amd64.iso'
    stub_request(:head, archive).to_return(status: 200)
    stub_request(:head, iso).to_return(status: 404)
    ProxyAPI::TFTP.any_instance.expects(:fetch_and_process_json).twice.returns(true)

    result = service.call
    assert_equal ["Boot file not available, download will fail: #{iso}"], result[:warnings]
    assert_equal 2, result[:results].sole[:request_count]
  end

  test 'network errors in the advisory check do not prevent proxy requests' do
    service = service_with_source(prefix: 'http://mirror.example.test')
    proxy = mock('proxy')
    proxy.stubs(id: 42, url: 'https://proxy.example.test')
    service.stubs(:selected_proxies).returns([proxy])
    Foreman::BootloaderUniverse::Download.stubs(:universe_capable?).returns(true)
    stub_request(:head, 'http://mirror.example.test/images/boot.iso').to_raise(SocketError)
    ProxyAPI::TFTP.any_instance.expects(:fetch_and_process_json).once.returns(true)

    result = service.call
    assert_equal 1, result[:warnings].size
    assert result[:results].sole[:accepted]
  end

  test 'recipe failures are reported without internal exception codes' do
    os = Debian.new(name: 'Ubuntu With Spaces', major: '26', minor: '04', release_name: 'resolute')
    source = mock('source')
    source.stubs(architectures: [@architecture], prefix_for: 'https://mirror.example.test')
    service = Foreman::BootloaderUniverse::Download.new(operatingsystem: os, source: source)

    error = assert_raises(Foreman::BootloaderUniverse::Download::InvalidRequest) { service.call }

    assert_equal 'Invalid operating system universe path', error.message
  end

  private

  def service_with_source(prefix: 'https://mirror.example.test')
    source = mock('source')
    source.stubs(architectures: [@architecture], prefix_for: prefix, legacy_provider_for: mock('provider'))
    Foreman::BootloaderUniverse::Download.new(operatingsystem: @os, source: source)
  end
end
