require 'integration_test_helper'

class RoutingIntegrationTest < ActionDispatch::IntegrationTest
  test "should go to v2 controller for /v2 passed in URL" do
    assert_recognizes({:controller => "api/v2/domains", :action => "index", :apiv => "v2", :format => "json"}, "/api/v2/domains")
  end

  test "registration API is available at /api/register and legacy /register" do
    assert_recognizes({controller: "api/v2/registration", action: "global", apiv: "v2", format: "json"}, {path: "/api/register", method: :get})
    assert_recognizes({controller: "api/v2/registration", action: "host", apiv: "v2", format: "json"}, {path: "/api/register", method: :post})
    assert_recognizes({controller: "api/v2/registration", action: "global"}, {path: "/register", method: :get})
    assert_recognizes({controller: "api/v2/registration", action: "host"}, {path: "/register", method: :post})
  end
end
