module Hostext
  module UINotifications
    def self.prepended(base)
      base.before_destroy :remove_ui_notifications
    end

    # Extend #built to deliver notification only when the build was successful
    def built(installed = true)
      super.tap do |result|
        next unless result && installed

        # Use different notification for registration vs provisioning
        if managed?
          ::UINotifications::Hosts::BuildCompleted.deliver!(self)
        else
          ::UINotifications::Hosts::Registered.deliver!(self)
        end
      end
    end

    def remove_ui_notifications
      ::UINotifications::Hosts::Destroy.deliver!(self)
      true
    end
  end
end
