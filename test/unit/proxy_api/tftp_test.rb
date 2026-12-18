require 'test_helper'

class ProxyAPI::TFTPTest < ActiveSupport::TestCase
  test 'requests bootloader archive processing' do
    api = ProxyAPI::TFTP.new(url: 'http://proxy.example.test')
    request = { extract: { source: 'https://mirror.example.test/boot.iso', type: 'iso' } }
    api.expects(:post).with(request.to_json, 'fetch_and_process', content_type: :json).returns(stub(code: 202))

    assert api.fetch_and_process_json(request)
  end

  test 'checks bootloader universe readiness with the requested paths' do
    api = ProxyAPI::TFTP.new(url: 'http://proxy.example.test')
    query = {
      targetos: 'centos_stream', release: '10', arch: 'x86_64',
      universe_kernel: 'bootloader-universe/pxegrub2/centos_stream/10/x86_64/vmlinuz',
      universe_initrd: 'bootloader-universe/pxegrub2/centos_stream/10/x86_64/initrd.img'
    }
    response = mock('response')
    api.expects(:get).with('universe_boot_files', query: query).returns(response)
    api.expects(:parse).with(response).returns('ready' => true)

    assert api.universe_boot_files_ready?(query)
  end

  test 'removes bootloader universe files for an operating system release' do
    api = ProxyAPI::TFTP.new(url: 'http://proxy.example.test')
    path = 'universe_boot_files?targetos=debian&release=12&foreman_id=123'
    request = mock('delete request')
    response = mock('response')
    api.stubs(:resource).returns(request)
    request.expects(:[]).with(path).returns(request)
    request.expects(:delete).returns(response)
    api.expects(:parse).never

    assert api.delete_universe_boot_files(targetos: 'debian', release: '12', foreman_id: 123)
  end

  test 'treats an unavailable readiness endpoint as unready' do
    api = ProxyAPI::TFTP.new(url: 'http://proxy.example.test')
    api.stubs(:get).raises(RestClient::ResourceNotFound)

    assert_not api.universe_boot_files_ready?({})
  end

  test 'checks whether the HTTPBoot ISO URL is served' do
    api = ProxyAPI::TFTP.new(url: 'http://proxy.example.test')
    url = 'http://proxy.example.test:8000/httpboot/bootloader-universe/ubuntu/boot.iso'
    resource = mock('HTTPBoot resource')
    RestClient::Resource.expects(:new).with(url, kind_of(Hash)).returns(resource)
    resource.expects(:head).returns(stub(code: 200))

    assert api.httpboot_file_ready?(url)
  end
end
