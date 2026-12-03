require 'test_helper'

class Api::V2::OperatingsystemsControllerTest < ActionController::TestCase
  context 'index test' do
    def setup
      @org = FactoryBot.create(:organization)
      @loc = FactoryBot.create(:location)
    end

    test "should get index" do
      get :index
      assert_response :success
      assert_not_nil assigns(:operatingsystems)
    end

    test "should get index with organization and location params" do
      get :index, params: { :location_id => @loc.id, :organization_id => @org.id}
      assert_response :success
      assert_not_nil assigns(:operatingsystems)
    end
  end

  test "should show os" do
    get :show, params: { :id => operatingsystems(:redhat).to_param }
    assert_response :success
    assert_not_nil assigns(:operatingsystem)
    show_response = ActiveSupport::JSON.decode(@response.body)
    assert !show_response.empty?
  end

  test "should dispatch an explicitly selected medium and proxy for boot file sync" do
    os = operatingsystems(:redhat)
    medium = media(:one)
    result = {
      operatingsystem_id: os.id,
      warnings: ['Boot file not available, download will fail: http://mirror.example.test/boot.iso'],
      results: [
        { smart_proxy_id: 9, architecture: 'x86_64', accepted: true, request_count: 1 },
      ],
    }
    service = mock('boot file downloader')
    service.expects(:call).returns(result)
    Foreman::BootloaderUniverse::Download.expects(:new).with do |arguments|
      arguments[:operatingsystem] == os && arguments[:source].medium == medium &&
        arguments[:smart_proxy_ids] == ['9']
    end.returns(service)

    post :sync_boot_files, params: { id: os.id, medium_id: medium.id, smart_proxy_ids: ['9'] }
    assert_response :accepted
    assert_equal medium.id, JSON.parse(@response.body)['medium_id']
    assert_equal result[:results].first[:smart_proxy_id], JSON.parse(@response.body)['results'].first['smart_proxy_id']
    assert_equal result[:warnings], JSON.parse(@response.body)['warnings']
  end

  test 'infers the only eligible installation medium' do
    os = operatingsystems(:redhat)
    nfs_medium = FactoryBot.create(:medium, path: 'nfs://mirror.example.test/export')
    os.media << nfs_medium
    service = mock('boot file downloader')
    service.expects(:call).returns(results: [{ request_count: 1 }])
    Foreman::BootloaderUniverse::Download.expects(:new).with do |arguments|
      arguments[:source].medium == media(:one)
    end.returns(service)

    post :sync_boot_files, params: { id: os.id }

    assert_response :accepted
    assert_equal media(:one).id, JSON.parse(@response.body)['medium_id']
  end

  test 'requires a medium ID when several eligible installation media exist' do
    os = operatingsystems(:redhat)
    os.media << FactoryBot.create(:medium, path: 'https://mirror.example.test/kickstart')
    Foreman::BootloaderUniverse::Download.expects(:new).never

    post :sync_boot_files, params: { id: os.id }

    assert_response :unprocessable_entity
    assert_includes @response.body, 'Specify medium_id'
  end

  test 'rejects a typed source instead of silently inferring a different medium' do
    Foreman::BootloaderUniverse::Download.expects(:new).never

    post :sync_boot_files, params: { id: operatingsystems(:redhat).id, source: { type: 'medium', id: media(:unused).id } }

    assert_response :unprocessable_entity
    assert_includes @response.body, 'with medium_id'
  end

  test 'directs Katello users to sync the kickstart repository when the OS has no media' do
    Foreman::BootloaderUniverse::Download.expects(:new).never

    post :sync_boot_files, params: { id: operatingsystems(:no_hosts_os).id }

    assert_response :unprocessable_entity
    assert_includes @response.body, 'sync the kickstart repository'
  end

  test "should create os" do
    assert_difference('Operatingsystem.count') do
      post :create, params: { :operatingsystem => os_params }
    end
    assert_response :created
    assert_not_nil assigns(:operatingsystem)
  end

  test "should create os with name and major version only" do
    os_params = minimum_required_os_params
    assert_difference('Operatingsystem.count') do
      post :create, params: { :operatingsystem => os_params}
    end
    assert_response :created
    response = JSON.parse(@response.body)
    assert response.key?('name')
    assert response.key?('major')
    assert_equal response['name'], os_params[:name]
    assert_equal response['major'], os_params[:major]
  end

  test "should create os with family" do
    os_params = minimum_required_os_params.merge(:family => 'Redhat')
    assert_difference('Operatingsystem.count') do
      post :create, params: { :operatingsystem => os_params }
    end
    assert_response :created
    response = JSON.parse(@response.body)
    assert response.key?('family')
    assert_equal response['family'], os_params[:family]
  end

  test "should create os with description" do
    description = RFauxFactory.gen_utf8(255)
    os_params = minimum_required_os_params.merge(:description => description)
    assert_difference('Operatingsystem.count') do
      post :create, params: { :operatingsystem => os_params }
    end
    assert_response :created
    response = JSON.parse(@response.body)
    assert response.key?('description')
    assert_equal response['description'], description
  end

  test "should create with password hash" do
    os_params = minimum_required_os_params.merge(:password_hash => 'SHA512')
    assert_difference('Operatingsystem.count') do
      post :create, params: { :operatingsystem => os_params }
    end
    assert_response :created
    response = JSON.parse(@response.body)
    assert response.key?('password_hash')
    assert_equal response['password_hash'], os_params[:password_hash]
  end

  test "should not create os with invalid name" do
    os_params = minimum_required_os_params.merge(:name => '')
    assert_difference('Operatingsystem.count', 0) do
      post :create, params: { :operatingsystem => os_params }
    end
    assert_response :unprocessable_entity
  end

  test "should not create os with invalid family" do
    os_params = minimum_required_os_params.merge(:family => 'NON_EXISTENT_OS')
    assert_difference('Operatingsystem.count', 0) do
      post :create, params: { :operatingsystem => os_params }
    end
    assert_response :unprocessable_entity
  end

  test "should not create os with too long description" do
    os_params = minimum_required_os_params.merge(:description => RFauxFactory.gen_alpha(256))
    assert_difference('Operatingsystem.count', 0) do
      post :create, params: { :operatingsystem => os_params }
    end
    assert_response :unprocessable_entity
  end

  test "should not create os with invalid password_hash" do
    os_params = minimum_required_os_params.merge(:password_hash => 'INVALID_HASH')
    assert_difference('Operatingsystem.count', 0) do
      post :create, params: { :operatingsystem => os_params }
    end
    assert_response :unprocessable_entity
  end

  test "should not create os with same name major and minor" do
    os = operatingsystems(:redhat)
    assert_difference('Operatingsystem.count', 0) do
      post :create, params: { :operatingsystem => { :name => os.name, :major => os.major, :minor => os.minor } }
    end
    assert_response :unprocessable_entity
  end

  test "should not create os with same name and major version only" do
    os = FactoryBot.create(:operatingsystem, minimum_required_os_params)
    assert_difference('Operatingsystem.count', 0) do
      post :create, params: { :operatingsystem => { :name => os.name, :major => os.major } }
    end
    assert_response :unprocessable_entity
  end

  test "should not update os with invalid name" do
    os = operatingsystems(:redhat)
    put :update, params: { :id => os.id, :operatingsystem => { :name => '' } }
    assert_response :unprocessable_entity
  end

  test "should update os description" do
    os = operatingsystems(:redhat)
    new_description = 'rhel new description'
    put :update, params: { :id => os.id, :operatingsystem => { :description => new_description } }
    assert_response :success
    response = JSON.parse(@response.body)
    assert response.key?('description')
    assert_equal response['description'], new_description
  end

  test "should update os minor version" do
    os = operatingsystems(:redhat)
    new_minor = '2'
    put :update, params: { :id => os.id, :operatingsystem => { :minor => new_minor } }
    assert_response :success
    response = JSON.parse(@response.body)
    assert response.key?('minor')
    assert_equal response['minor'], new_minor
  end

  test "should update os major version" do
    os = operatingsystems(:redhat)
    new_major = '7'
    put :update, params: { :id => os.id, :operatingsystem => { :major => new_major } }
    assert_response :success
    response = JSON.parse(@response.body)
    assert response.key?('major')
    assert_equal response['major'], new_major
  end

  test "should update os family" do
    os = operatingsystems(:redhat)
    new_family = 'Coreos'
    put :update, params: { :id => os.id, :operatingsystem => { :family => new_family } }
    assert_response :success
    response = JSON.parse(@response.body)
    assert response.key?('family')
    assert_equal response['family'], new_family
  end

  test "should not update os with invalid family" do
    os = operatingsystems(:redhat)
    put :update, params: { :id => os.id, :operatingsystem => { :family => 'INVALID_FAMILY' } }
    assert_response :unprocessable_entity
  end

  test "should create os with os parameters" do
    os_with_params = os_params.merge(:os_parameters_attributes => {'0' => {:name => "foo", :value => "bar"}})
    assert_difference('OsParameter.count') do
      assert_difference('Operatingsystem.count') do
        post :create, params: { :operatingsystem => os_with_params }
      end
    end
    assert_response :created
    assert_not_nil assigns(:operatingsystem)
  end

  test "should not create os without version" do
    assert_difference('Operatingsystem.count', 0) do
      post :create, params: { :operatingsystem => os_params.except(:major) }
    end
    assert_response :unprocessable_entity
  end

  test "should update os" do
    name = 'new_name'
    put :update, params: { :id => operatingsystems(:redhat).to_param, :operatingsystem => { :name => name } }
    assert_response :success
    response = JSON.parse(@response.body)
    assert_equal name, response['name']
  end

  test "should destroy os" do
    assert_difference('Operatingsystem.count', -1) do
      delete :destroy, params: { :id => operatingsystems(:no_hosts_os).to_param }
    end
    assert_response :success
  end

  test "should update associated architectures by ids with UNWRAPPED node" do
    os = operatingsystems(:redhat)
    assert_difference('os.architectures.count') do
      put :update, params: { :id => os.to_param, :operatingsystem => { },
                             :architectures => [{ :id => architectures(:x86_64).id }, { :id => architectures(:sparc).id }] }
    end
    assert_response :success
  end

  test "should update associated architectures by name with UNWRAPPED node" do
    os = operatingsystems(:redhat)
    assert_difference('os.architectures.count') do
      put :update, params: { :id => os.to_param, :operatingsystem => { },
                             :architectures => [{ :name => architectures(:x86_64).name }, { :name => architectures(:sparc).name }] }
    end
    assert_response :success
  end

  test "should add association of architectures by ids with WRAPPED node" do
    os = operatingsystems(:redhat)
    assert_difference('os.architectures.count') do
      put :update, params: { :id => os.to_param, :operatingsystem => { :architectures => [{ :id => architectures(:x86_64).id }, { :id => architectures(:sparc).id }] } }
    end
    assert_response :success
  end

  test "should add association of architectures by name with WRAPPED node" do
    os = operatingsystems(:redhat)
    assert_difference('os.architectures.count') do
      put :update, params: { :id => os.to_param, :operatingsystem => { :architectures => [{ :name => architectures(:x86_64).name }, { :name => architectures(:sparc).name }] } }
    end
    assert_response :success
  end

  test "should remove association of architectures with WRAPPED node" do
    os = operatingsystems(:redhat)
    assert_difference('os.architectures.count', -1) do
      put :update, params: { :id => os.to_param, :operatingsystem => {:architectures => [] } }
    end
    assert_response :success
  end

  test "should show os if id is fullname" do
    get :show, params: { :id => operatingsystems(:centos5_3).fullname }
    assert_response :success
    assert_equal operatingsystems(:centos5_3), assigns(:operatingsystem)
  end

  test "should show os if id is description" do
    get :show, params: { :id => operatingsystems(:redhat).description }
    assert_response :success
    assert_equal operatingsystems(:redhat), assigns(:operatingsystem)
  end

  test "user without view_params permission can't see os parameters" do
    os_with_parameter = FactoryBot.create(:operatingsystem, :with_parameter)
    setup_user "view", "operatingsystems"
    get :show, params: { :id => os_with_parameter.to_param, :format => 'json' }
    assert_empty JSON.parse(response.body)['parameters']
  end

  test "user with view_params permission can see os parameters" do
    os_with_parameter = FactoryBot.create(:operatingsystem, :with_parameter)
    setup_user "view", "operatingsystems"
    setup_user "view", "params"
    get :show, params: { :id => os_with_parameter.to_param, :format => 'json' }
    assert_not_empty JSON.parse(response.body)['parameters']
  end

  context 'hidden parameters' do
    test "should show a os parameter as hidden unless show_hidden_parameters is true" do
      os = FactoryBot.create(:operatingsystem)
      os.os_parameters.create!(:name => "foo", :value => "bar", :hidden_value => true)
      get :show, params: { :id => os.id }
      show_response = ActiveSupport::JSON.decode(@response.body)
      assert_equal '*****', show_response['parameters'].first['value']
    end

    test "should show a os parameter as unhidden when show_hidden_parameters is true" do
      os = FactoryBot.create(:operatingsystem)
      os.os_parameters.create!(:name => "foo", :value => "bar", :hidden_value => true)
      get :show, params: { :id => os.id, :show_hidden_parameters => 'true' }
      show_response = ActiveSupport::JSON.decode(@response.body)
      assert_equal 'bar', show_response['parameters'].first['value']
    end
  end

  test "should update existing operatingsystem parameters" do
    operatingsystem = FactoryBot.create(:operatingsystem)
    param_params = { :name => "foo", :value => "bar" }
    operatingsystem.os_parameters.create!(param_params)
    put :update, params: { :id => operatingsystem.id, :operatingsystem => { :os_parameters_attributes => [{ :name => param_params[:name], :value => "new_value" }] } }
    assert_response :success
    assert param_params[:name], operatingsystem.parameters.first.name
  end

  test "should delete existing os parameters" do
    operatingsystem = FactoryBot.create(:operatingsystem)
    param_1 = { :name => "foo", :value => "bar" }
    param_2 = { :name => "boo", :value => "test" }
    operatingsystem.os_parameters.create!([param_1, param_2])
    put :update, params: { :id => operatingsystem.id, :operatingsystem => { :os_parameters_attributes => [{ :name => param_1[:name], :value => "new_value" }] } }
    assert_response :success
    assert_equal 1, operatingsystem.parameters.count
  end

  private

  def os_params
    {
      :name  => "awsome_os",
      :major => "1",
      :minor => "2",
    }
  end

  def minimum_required_os_params
    {
      :name  => RFauxFactory.gen_alpha,
      :major => RFauxFactory.gen_numeric_string(rand(1..5)),
    }
  end
end
