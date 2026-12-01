require 'test_helper'
require 'notifications_test_helper'

class UINotificationsHostsRegisteredTest < ActiveSupport::TestCase
  include NotificationBlueprintSeeds

  test 'create new host registration notification' do
    host.update_attribute(:build, true)
    assert_difference("blueprint.notifications.where(:subject => host).count", 1) do
      assert host.built
    end
  end

  test 'multiple registration events should update current registration notification' do
    assert_difference("Notification.where(:subject => host).count", 1) do
      host.built
      host.setBuild
      host.built
    end
  end

  private

  def host
    @host ||= FactoryBot.build(:host, :managed => false)
  end

  def blueprint
    @blueprint ||= NotificationBlueprint.find_by(name: 'host_registered')
  end
end
