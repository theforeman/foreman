attribute :authentication_type
attributes :user, :tenant, :domain, :project_domain_name, :project_domain_id,
  :if => ->(resource) { resource.password_authentication? }
attribute :application_credential_id, :if => ->(resource) { resource.application_credentials? }
