class AddHostRegisteredNotificationBlueprint < ActiveRecord::Migration[7.0]
  def up
    return if NotificationBlueprint.find_by(name: 'host_registered')

    blueprint = {
      group: N_('Hosts'),
      name: 'host_registered',
      message: N_('%{subject} has been registered successfully'),
      level: 'success',
      actions:
      {
        links:
        [
          path_method: :host_details_page_path,
          title: N_('Details'),
        ],
      },
    }

    UINotifications::Seed.new(blueprint).configure
  end

  def down
    NotificationBlueprint.find_by(name: 'host_registered')&.destroy
  end
end
