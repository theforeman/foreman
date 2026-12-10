require 'test_helper'

class NotificationRecipientTest < ActiveSupport::TestCase
  should validate_presence_of(:notification)
  should validate_presence_of(:user)

  test "seen should defaults to false" do
    recipient = NotificationRecipient.new
    assert_equal false, recipient.seen
  end

  test "should return unseen notifications" do
    id = FactoryBot.create(:notification_recipient).id
    assert NotificationRecipient.unseen.pluck(:id).include?(id)
  end

  test "broadcasting notification updates leaves the user cache invalidated" do
    recipient = FactoryBot.create(:notification_recipient)
    cache_handler = UINotifications::CacheHandler.new(recipient.user_id)
    cache_handler.payload
    cache_key = "notification-#{recipient.user_id}"
    assert_not_nil Rails.cache.read(cache_key, raw: true)

    NotificationChannel.expects(:broadcast_to).with do |user, data|
      user == recipient.user &&
        JSON.parse(data[:payload])['notifications'].any? { |item| item['id'] == recipient.id && item['seen'] }
    end

    recipient.update!(seen: true)

    assert_nil Rails.cache.read(cache_key, raw: true)
  end

  test "destroying triggers clearing user cache" do
    recipient = FactoryBot.create(:notification_recipient)
    UINotifications::CacheHandler.any_instance
                                 .expects(:clear)
    recipient.destroy
  end
end
