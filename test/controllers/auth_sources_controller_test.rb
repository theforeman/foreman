require 'test_helper'

class AuthSourcesControllerTest < ActionController::TestCase
  basic_index_test

  test 'lists only OIDC providers visible to the user' do
    user = FactoryBot.create(:user)
    visible, other = FactoryBot.create_list(:auth_source_oidc, 2,
      :organizations => user.organizations, :locations => user.locations)
    setup_user('view', 'authenticators', "id = #{visible.id}", user)

    get :index, :session => set_session_user(user)

    assert_response :success
    assert_equal [visible.id], assigns(:auth_source_oidcs).map(&:id)
    assert_includes @response.body, visible.oidc_issuer
    refute_includes @response.body, other.oidc_issuer
  end
end
