module Hostext
  module Search
    extend ActiveSupport::Concern

    included do
      include ScopedSearchExtensions
      include ConfigurationStatusScopedSearch
      include SmartProxyHostExtensions

      has_many :search_parameters, :class_name => 'Parameter', :foreign_key => :reference_id
      belongs_to :search_users, :class_name => 'User', :foreign_key => :owner_id
      belongs_to :usergroups, :class_name => 'Usergroup', :foreign_key => :owner_id

      scoped_search :on => :name,          :complete_value => true, :default_order => true
      scoped_search :on => :last_report,   :complete_value => true, :only_explicit => true
      scoped_search :on => :created_at,    :complete_value => true, :only_explicit => true
      scoped_search :on => :comment,       :complete_value => true
      scoped_search :on => :enabled,       :complete_value => {:true => true, :false => false}, :rename => :'status.enabled', :aliases => [:'configuration_status.enabled']
      scoped_search :on => :managed,       :complete_value => {:true => true, :false => false}
      scoped_search :on => :owner_type,    :complete_value => true, :only_explicit => true
      scoped_search :on => :owner_id,      :complete_enabled => false, :only_explicit => true, :validator => ScopedSearch::Validators::INTEGER
      scoped_search :on => :id,            :complete_enabled => false, :only_explicit => true, :validator => ScopedSearch::Validators::INTEGER
      scoped_search :on => :pxe_loader, :complete_value => Operatingsystem.all_loaders_map.to_h { |k, _v| [k.tr(' ', '_').to_sym, k] }.except(:None), :only_explicit => true, :operators => ['=']

      scoped_search :relation => :last_report_object, :on => :origin, :only_explicit => true, :ext_method => :search_by_origin

      scoped_search :relation => :configuration_status_object, :on => :status, :offset => 0, :word_size => ConfigReport::BIT_NUM * 4, :rename => :'status.interesting', :complete_value => {:true => true, :false => false}, :only_explicit => true, :aliases => [:'configuration_status.interesting']
      scoped_search_status "applied",         :relation => :configuration_status_object, :on => :status, :rename => :'status.applied', :aliases => ['configuration_status.applied']
      scoped_search_status "restarted",       :relation => :configuration_status_object, :on => :status, :rename => :'status.restarted', :aliases => ['configuration_status.restarted']
      scoped_search_status "failed",          :relation => :configuration_status_object, :on => :status, :rename => :'status.failed', :aliases => ['configuration_status.failed']
      scoped_search_status "failed_restarts", :relation => :configuration_status_object, :on => :status, :rename => :'status.failed_restarts', :aliases => ['configuration_status.failed_restarts']
      scoped_search_status "skipped",         :relation => :configuration_status_object, :on => :status, :rename => :'status.skipped', :aliases => ['configuration_status.skipped']
      scoped_search_status "pending",         :relation => :configuration_status_object, :on => :status, :rename => :'status.pending', :aliases => ['configuration_status.pending']

      scoped_search :relation => :build_status_object, :on => :status, :rename => :build_status, :only_explicit => true, :operators => ['=', '!=', '<>'], :complete_value => {
        built: HostStatus::BuildStatus::BUILT,
        pending: HostStatus::BuildStatus::PENDING,
        token_expired: HostStatus::BuildStatus::TOKEN_EXPIRED,
        build_failed: HostStatus::BuildStatus::BUILD_FAILED,
      }

      scoped_search :on => :global_status, :complete_value => { :ok => HostStatus::Global::OK, :warning => HostStatus::Global::WARN, :error => HostStatus::Global::ERROR }, :only_explicit => true
      scoped_search :relation => :model,       :on => :name,    :complete_value => true,  :rename => :model
      scoped_search :relation => :hostgroup,   :on => :name,    :complete_value => true,  :rename => :hostgroup
      scoped_search :relation => :hostgroup,   :on => :name,    :complete_enabled => false, :rename => :hostgroup_name, :only_explicit => true
      scoped_search :relation => :hostgroup,   :on => :title,   :complete_value => true,  :rename => :hostgroup_fullname
      scoped_search :relation => :hostgroup,   :on => :title,   :complete_value => true,  :rename => :hostgroup_title, :only_explicit => true
      scoped_search :relation => :hostgroup,   :on => :id,      :complete_enabled => false, :rename => :hostgroup_id, :only_explicit => true, :validator => ScopedSearch::Validators::INTEGER
      scoped_search :relation => :hostgroup,   :on => :title,   :complete_value => true,  :rename => :parent_hostgroup, :only_explicit => true, :ext_method => :search_by_hostgroup_and_descendants, :operators => ['= ', '!= ', '~ ', '!~ ', '^ ', '!^ ']
      scoped_search :relation => :domain,      :on => :name,    :complete_value => true,  :rename => :domain
      scoped_search :relation => :domain,      :on => :id,      :complete_enabled => false, :rename => :domain_id, :only_explicit => true, :validator => ScopedSearch::Validators::INTEGER
      scoped_search :relation => :realm,       :on => :name,    :complete_value => true, :rename => :realm
      scoped_search :relation => :realm,       :on => :id,      :complete_enabled => false, :rename => :realm_id, :only_explicit => true, :validator => ScopedSearch::Validators::INTEGER
      scoped_search :relation => :architecture, :on => :name,    :complete_value => true, :rename => :architecture
      scoped_search :relation => :puppet_proxy, :on => :name,    :complete_value => true, :rename => :puppetmaster, :only_explicit => true
      scoped_search :on => :puppet_proxy_id, :complete_value => false, :only_explicit => true, :validator => ScopedSearch::Validators::INTEGER
      scoped_search :relation => :puppet_ca_proxy, :on => :name, :complete_value => true, :rename => :puppet_ca, :only_explicit => true
      scoped_search :relation => :puppet_proxy, :on => :name, :complete_value => true, :rename => :smart_proxy, :ext_method => :search_by_proxy, :only_explicit => true, :operators => ['= ', '!= ', '~ ', '!~ ']
      scoped_search :relation => :compute_resource, :on => :name,    :complete_value => true, :rename => :compute_resource
      scoped_search :relation => :compute_resource, :on => :id,      :complete_enabled => false, :rename => :compute_resource_id, :only_explicit => true, :validator => ScopedSearch::Validators::INTEGER
      scoped_search :relation => :image, :on => :name, :complete_value => true, :rename => :image

      scoped_search :relation => :operatingsystem, :on => :name,        :complete_value => true, :rename => :os
      scoped_search :relation => :operatingsystem, :on => :description, :complete_value => true, :rename => :os_description
      scoped_search :relation => :operatingsystem, :on => :title,       :complete_value => true, :rename => :os_title
      scoped_search :relation => :operatingsystem, :on => :major,       :complete_value => true, :rename => :os_major, :only_explicit => true, :ext_method => :search_by_os_major, :operators => ['= ', '!= ', '> ', '< ', '<= ', '>= ', '~ ', '!~ ']
      scoped_search :relation => :operatingsystem, :on => :minor,       :complete_value => true, :rename => :os_minor, :only_explicit => true, :ext_method => :search_by_os_minor, :operators => ['= ', '!= ', '> ', '< ', '<= ', '>= ', '~ ', '!~ ']
      scoped_search :relation => :operatingsystem, :on => :id,          :complete_enabled => false, :rename => :os_id, :only_explicit => true, :validator => ScopedSearch::Validators::INTEGER

      scoped_search :relation => :primary_interface, :on => :ip, :complete_value => true
      scoped_search :relation => :interfaces, :on => :ip, :complete_value => true, :rename => :has_ip, :only_explicit => true
      scoped_search :relation => :primary_interface, :on => :ip6, :complete_value => true
      scoped_search :relation => :interfaces, :on => :ip6, :complete_value => true, :rename => :has_ip6, :only_explicit => true
      scoped_search :relation => :interfaces, :on => :mac, :complete_value => true, :rename => :has_mac, :only_explicit => true

      scoped_search :relation => :fact_values, :on => :value, :in_key => :fact_names, :on_key => :name, :rename => :facts, :complete_value => true, :only_explicit => true, :ext_method => :search_cast_facts, :operators => ['= ', '!= ', '> ', '< ', '<= ', '>= ', '~ ', '!~ ']
      scoped_search :relation => :search_parameters, :on => :name, :complete_value => true, :rename => :params_name, :ext_method => :search_by_param_name, :only_explicit => true
      scoped_search :relation => :search_parameters, :on => :searchable_value, :in_key => :search_parameters, :on_key => :name, :complete_value => true, :rename => :params, :ext_method => :search_by_params, :only_explicit => true, :operators => ['= ', '~ ']

      scoped_search :relation => :reported_data, :on => :boot_time, :rename => 'boot_time', :only_explicit => true
      scoped_search :relation => :reported_data, :on => :boot_time, :rename => 'reported.boot_time', :only_explicit => true
      scoped_search :relation => :reported_data, :on => :virtual, :rename => 'reported.virtual', :complete_value => {:true => true, :false => false}
      scoped_search :relation => :reported_data, :on => :ram, :rename => 'reported.ram', :only_explicit => true
      scoped_search :relation => :reported_data, :on => :sockets, :rename => 'reported.sockets', :only_explicit => true
      scoped_search :relation => :reported_data, :on => :cores, :rename => 'reported.cores', :only_explicit => true
      scoped_search :relation => :reported_data, :on => :disks_total, :rename => 'reported.disks_total', :only_explicit => true
      scoped_search :relation => :reported_data, :on => :kernel_version, :rename => 'reported.kernel_version', :only_explicit => true
      scoped_search :relation => :reported_data, :on => :bios_vendor, :rename => 'reported.bios_vendor'
      scoped_search :relation => :reported_data, :on => :bios_release_date, :rename => 'reported.bios_release_date'
      scoped_search :relation => :reported_data, :on => :bios_version, :rename => 'reported.bios_version'
      scoped_search :relation => :reported_data, :on => :cloud_provider, :rename => 'reported.cloud_provider', :complete_value => true
      scoped_search :relation => :reported_data, :on => :aws_account_id, :rename => 'reported.aws_account_id', :only_explicit => true
      scoped_search :relation => :reported_data, :on => :aws_region, :rename => 'reported.aws_region', :only_explicit => true
      scoped_search :relation => :reported_data, :on => :aws_instance_id, :rename => 'reported.aws_instance_id', :only_explicit => true
      scoped_search :relation => :reported_data, :on => :azure_subscription_id, :rename => 'reported.azure_subscription_id', :only_explicit => true
      scoped_search :relation => :reported_data, :on => :azure_instance_id, :rename => 'reported.azure_instance_id', :only_explicit => true
      scoped_search :relation => :reported_data, :on => :gcp_project_id, :rename => 'reported.gcp_project_id', :only_explicit => true
      scoped_search :relation => :reported_data, :on => :gcp_instance_id, :rename => 'reported.gcp_instance_id', :only_explicit => true

      scoped_search :relation => :location, :on => :title, :rename => :location, :complete_value => true, :only_explicit => true
      scoped_search :on => :location_id, :complete_enabled => false, :only_explicit => true, :validator => ScopedSearch::Validators::INTEGER
      scoped_search :relation => :organization, :on => :title, :rename => :organization, :complete_value => true, :only_explicit => true
      scoped_search :on => :organization_id, :complete_enabled => false, :only_explicit => true, :validator => ScopedSearch::Validators::INTEGER

      scoped_search :relation => :subnet,          :on => :network,     :complete_value => false, :rename => :subnet
      scoped_search :relation => :subnet,          :on => :name,        :complete_value => false, :rename => 'subnet.name'
      scoped_search :relation => :subnet6,         :on => :network,     :complete_value => false, :rename => :subnet6
      scoped_search :relation => :subnet6,         :on => :name,        :complete_value => false, :rename => 'subnet6.name'
      scoped_search :on => :uuid,                                       :complete_value => true
      scoped_search :on => :build,                                      :complete_value => {:true => true, :false => false}
      scoped_search :on => :installed_at,                               :complete_value => true, :only_explicit => true

      scoped_search :relation => :provision_interface, :on => :mac, :complete_value => true

      scoped_search :relation => :search_users, :on => :login,     :complete_value => true, :only_explicit => true, :rename => :'user.login', :operators => ['= ', '~ '], :ext_method => :search_by_user, :aliases => [:owner]
      scoped_search :relation => :search_users, :on => :firstname, :complete_value => true, :only_explicit => true, :rename => :'user.firstname', :operators => ['= ', '~ '], :ext_method => :search_by_user
      scoped_search :relation => :search_users, :on => :lastname,  :complete_value => true, :only_explicit => true, :rename => :'user.lastname', :operators => ['= ', '~ '], :ext_method => :search_by_user
      scoped_search :relation => :search_users, :on => :mail,      :complete_value => true, :only_explicit => true, :rename => :'user.mail',     :operators => ['= ', '~ '], :ext_method => :search_by_user
      scoped_search :relation => :usergroups,   :on => :name,      :complete_value => true, :only_explicit => true, :rename => :'usergroup.name', :aliases => [:usergroup]

      scoped_search :relation => :infrastructure_facet, :on => :foreman_instance, :rename => 'infrastructure_facet.foreman', :only_explicit => true, :operators => ['= ', '!= '], :complete_value => { :true => true, :false => false }
      scoped_search :relation => :infrastructure_facet, :on => :smart_proxy_id, :rename => 'infrastructure_facet.smart_proxy_id', :only_explicit => true, :validator => ScopedSearch::Validators::NUMERIC
    end

    module ClassMethods
      def search_by_origin(key, operator, value)
        condition = sanitize_sql_for_conditions(["#{Report.table_name}.origin #{operator} ?", value_to_sql(operator, value)])
        host_ids = Report.select(:host_id).where(condition).distinct.pluck(:host_id)

        return { conditions: '1 = 0' } if host_ids.empty?

        { conditions: "#{Host.table_name}.id IN (#{host_ids.join(',')})" }
      end

      def search_by_user(key, operator, value)
        clean_key = key.sub(/^.*\./, '')
        if value == "current_user"
          value = User.current.id
          clean_key = "id"
        elsif key == "owner"
          clean_key = "login"
        end
        key_name = User.connection.quote_column_name(clean_key)
        condition = sanitize_sql_for_conditions(["#{key_name} #{operator} ?", value_to_sql(operator, value)])

        user_ids = User.where(condition).reorder(nil).pluck(:id)

        return { conditions: '1 = 0' } if user_ids.empty?

        usergroup_ids = CachedUsergroupMember.where(user_id: user_ids)
                                             .reorder(nil)
                                             .distinct
                                             .pluck(:usergroup_id)

        sql = <<-SQL
          hosts.owner_id IS NOT NULL
            AND
          (
            (
              hosts.owner_type = 'User'
                AND
              hosts.owner_id IN (?)
            )
              OR
            (
              hosts.owner_type = 'Usergroup'
                AND
              hosts.owner_id IN (?)
            )
          )
        SQL

        { conditions: sanitize_sql_array([sql, user_ids, usergroup_ids]) }
      end

      # Negated operators have to be applied to the hosts, not to the hostgroup
      # titles, otherwise descendants of an excluded hostgroup would match
      # through their own title.
      NEGATED_HOSTGROUP_OPERATORS = {
        '<>' => '=',
        '!=' => '=',
        'NOT IN' => 'IN',
        'NOT LIKE' => 'LIKE',
        'NOT ILIKE' => 'ILIKE',
      }.freeze

      def search_by_hostgroup_and_descendants(key, operator, value)
        sql_operator = operator.strip
        negated = NEGATED_HOSTGROUP_OPERATORS.key?(sql_operator)
        sql_operator = NEGATED_HOSTGROUP_OPERATORS[sql_operator] if negated

        # The IN operator takes a comma separated list of values and needs its
        # placeholder wrapped in parentheses. Unlike regular fields, external
        # methods receive the raw value, so the list has to be split here.
        conditions = if sql_operator == 'IN'
                       sanitize_sql_for_conditions(['hostgroups.title IN (?)', value.split(',').map(&:strip)])
                     else
                       sanitize_sql_for_conditions(["hostgroups.title #{sql_operator} ?", value_to_sql(sql_operator, value)])
                     end
        hostgroup_ids = Hostgroup.unscoped.with_taxonomy_scope.where(conditions).flat_map(&:subtree_ids).uniq

        opts = if hostgroup_ids.empty?
                 negated ? '1 = 1' : '1 = 0'
               elsif negated
                 "(hosts.hostgroup_id IS NULL OR hosts.hostgroup_id NOT IN (#{hostgroup_ids.join(',')}))"
               else
                 "hosts.hostgroup_id IN (#{hostgroup_ids.join(',')})"
               end
        {conditions: opts}
      end

      def search_by_params(key, operator, value)
        key_name = key.sub(/^.*\./, '')

        if Parameter.find_by(name: key_name)&.key_type == 'boolean'
          # boolean value is saved as 't'/'f' in searchable_value column
          value = value.chr
        end

        condition = sanitize_sql_for_conditions(["name = ? and searchable_value #{operator} ?", key_name, value_to_sql(operator, value)])
        p = Parameter.where(condition).reorder(:priority)
        return {:conditions => '1 = 0'} if p.blank?

        max = p.first.priority
        condition = sanitize_sql_for_conditions(["name = ? and NOT(searchable_value #{operator} ?) and priority > ?", key_name, value_to_sql(operator, value), max])
        n = Parameter.where(condition).reorder(:priority)

        # Keep value searches on exact taxonomies; they do not rank parent vs. child overrides.
        conditions = param_conditions(parameter_references(p), expand_taxonomies: false)
        negate = param_conditions(parameter_references(n), expand_taxonomies: false)

        # If we have parameters but no valid conditions (e.g., all GroupParameters have nil hostgroup),
        # return no results instead of matching all hosts
        return {:conditions => '1 = 0'} if conditions.blank? && negate.blank?

        # If only the positive conditions are blank (orphaned), but we have negations,
        # we need to negate from a base of "all hosts"
        if conditions.blank? && negate.present?
          conditions = "NOT(#{negate})"
        elsif conditions.present? && negate.present?
          conditions += " AND NOT(#{negate})"
        end

        {:joins => :primary_interface, :conditions => conditions}
      end

      def search_by_param_name(_key, operator, value)
        sql_operator = operator.strip
        presence_search = ['IS NULL', 'IS NOT NULL'].include?(sql_operator)
        condition = if presence_search
                      'name IS NOT NULL'
                    elsif ['IN', 'NOT IN'].include?(sql_operator)
                      sanitize_sql_for_conditions(["name #{sql_operator} (?)", value.split(',').map(&:strip)])
                    else
                      sanitize_sql_for_conditions(["name #{sql_operator} ?", value_to_sql(sql_operator, value)])
                    end
        parameters = parameter_references(Parameter.where(condition))
        conditions = param_conditions(parameters, expand_taxonomies: true)

        return {:conditions => sql_operator == 'IS NULL' ? '1 = 1' : '1 = 0'} if conditions.blank?

        interface_parameter = parameters.key?('DomainParameter') || parameters.key?('SubnetParameter')
        interface_parameter &&= !parameters.key?('CommonParameter')

        if presence_search
          # Negate matching host IDs, not nullable association IDs. A host with
          # no hostgroup/domain must still match null? when it has no parameters.
          matching_hosts = Host.where(conditions)
          matching_hosts = matching_hosts.left_outer_joins(:primary_interface) if interface_parameter
          membership = sql_operator == 'IS NULL' ? 'NOT IN' : 'IN'
          return {:conditions => "hosts.id #{membership} (#{matching_hosts.select(:id).to_sql})"}
        end

        result = {:conditions => conditions}
        result[:joins] = :primary_interface if interface_parameter
        result
      end

      def search_by_proxy(key, operator, value)
        proxy_cond = sanitize_sql_for_conditions(["smart_proxies.name #{operator} ?", value_to_sql(operator, value)])
        joins_cond = sanitize_sql("LEFT JOIN smart_proxies ON smart_proxies.id IN (#{proxy_column_list})")
        host_ids = Host::Managed.reorder('')
                                .authorized(:view_hosts, Host)
                                .eager_load(proxy_join_tables)
                                .joins(joins_cond)
                                .where(proxy_cond)
                                .distinct
                                .pluck('hosts.id')
                                .join(',')
        host_ids = '-1' if host_ids.empty?
        {:conditions => "hosts.id IN (#{host_ids})"}
      end

      def search_cast_facts(key, operator, value)
        in_query = FactValue.unscoped.joins(:fact_name).select(:host_id).
                    where("#{FactName.table_name}.name = ?", key.split('.', 2).last).
                    where(cast_facts(FactValue.table_name, key, operator, value)).to_sql
        {
          :conditions => "#{Host::Managed.table_name}.id in (#{in_query})",
        }
      end

      def search_by_os_major(key, operator, value)
        column, value = if operator =~ /LIKE/
                          ['major', value]
                        else
                          ['CAST(major AS DECIMAL)', value.to_f]
                        end
        condition = sanitize_sql_for_conditions(["#{column} #{operator} ?", value_to_sql(operator, value)])
        operatingsystem_ids = Operatingsystem.select(:id).where(condition).pluck('operatingsystems.id').join(',')
        operatingsystem_ids = '-1' if operatingsystem_ids.empty?
        {:conditions => "hosts.operatingsystem_id IN (#{operatingsystem_ids})"}
      end

      def search_by_os_minor(key, operator, value)
        y, z = value.split(".")
        z ||= 0
        operatingsystem_ids = []
        Operatingsystem.where.not(minor: [nil, '']).find_each do |os|
          os_y, os_z = os.minor.split('.')
          os_z ||= 0
          operator_addition1 = (operator.length == 1) ? "=" : ""
          operator_addition2 = (operator == "=") ? "=" : ""
          operator = '!=' if operator == '<>'
          if operator =~ /ILIKE/
            match = /#{value}/.match?(os.minor)
            match = !match if operator.start_with?('NOT')
            operatingsystem_ids.append(os.id) if match
          elsif os_y.to_i.public_send(operator + operator_addition1, y.to_i)
            if os_y != y || os_z.to_i.public_send(operator + operator_addition2, z.to_i)
              operatingsystem_ids.append(os.id)
            end
          end
        end
        operatingsystem_ids = ['-1'] if operatingsystem_ids.empty?
        {:conditions => "hosts.operatingsystem_id IN (#{operatingsystem_ids.join(',')})"}
      end

      private

      def parameter_references(parameters)
        parameters.reorder(nil).distinct.pluck(:type, :reference_id).
          group_by(&:first).transform_values { |references| references.map(&:last).compact }
      end

      def param_conditions(parameters, expand_taxonomies:)
        return '1 = 1' if parameters.key?('CommonParameter')

        conditions = parameters.filter_map do |type, reference_ids|
          next if reference_ids.empty?

          column, ids = case type
                        when 'DomainParameter'
                          ['nics.domain_id', reference_ids]
                        when 'OsParameter'
                          ['hosts.operatingsystem_id', reference_ids]
                        when 'GroupParameter'
                          ['hosts.hostgroup_id', parameter_subtree_ids(Hostgroup, reference_ids)]
                        when 'HostParameter'
                          ['hosts.id', reference_ids]
                        when 'OrganizationParameter'
                          ['hosts.organization_id', expand_taxonomies ? Taxonomy.batch_subtree_ids(Organization.where(id: reference_ids).to_a) : reference_ids]
                        when 'LocationParameter'
                          ['hosts.location_id', expand_taxonomies ? Taxonomy.batch_subtree_ids(Location.where(id: reference_ids).to_a) : reference_ids]
                        when 'SubnetParameter'
                          ids = reference_ids.join(', ')
                          next "nics.subnet_id IN (#{ids}) OR nics.subnet6_id IN (#{ids})"
                        end

          "#{column} IN (#{ids.join(', ')})" if ids.present?
        end
        conditions.empty? ? "" : "( #{conditions.join(' OR ')} )"
      end

      def parameter_subtree_ids(model, reference_ids)
        subtrees = model.where(id: reference_ids).map(&:subtree)
        return [] if subtrees.empty?

        subtrees.reduce(:or).reorder(nil).pluck(:id)
      end
    end
  end
end
