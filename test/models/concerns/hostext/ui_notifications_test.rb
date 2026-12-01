require 'test_helper'
require 'notifications_test_helper'

class HostextUINotificationsTest < ActiveSupport::TestCase
  include NotificationBlueprintSeeds

  setup do
    User.current = FactoryBot.create(:user, :admin)
  end

  test 'managed host sends provisioned notification' do
    host = FactoryBot.create(:host, :managed)
    host.update_attribute(:build, true)

    assert host.managed?, "Host should be managed"

    assert_difference("provisioned_blueprint.notifications.where(:subject => host).count", 1) do
      assert_no_difference("registered_blueprint.notifications.where(:subject => host).count") do
        assert host.built
      end
    end
  end

  test 'unmanaged host sends registered notification' do
    host = FactoryBot.create(:host, :managed => false)
    host.update_attribute(:build, true)

    assert_not host.managed?, "Host should not be managed"

    assert_difference("registered_blueprint.notifications.where(:subject => host).count", 1) do
      assert_no_difference("provisioned_blueprint.notifications.where(:subject => host).count") do
        assert host.built
      end
    end
  end

  test 'no notification sent when build fails' do
    host = FactoryBot.create(:host, :managed => false)
    host.stubs(:save).returns(false)

    assert_no_difference("Notification.count") do
      host.built
    end
  end

  test 'no notification sent when installed is false' do
    host = FactoryBot.create(:host, :managed)
    host.update_attribute(:build, true)

    assert_no_difference("Notification.count") do
      host.built(false)
    end
  end

  private

  def provisioned_blueprint
    @provisioned_blueprint ||= NotificationBlueprint.find_by(name: 'host_build_completed')
  end

  def registered_blueprint
    @registered_blueprint ||= NotificationBlueprint.find_by(name: 'host_registered')
  end
end
