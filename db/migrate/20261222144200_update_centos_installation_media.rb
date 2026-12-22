class UpdateCentosInstallationMedia < ActiveRecord::Migration[7.0]
  class MigrationMedium < ApplicationRecord
    self.table_name = 'media'
  end

  class MigrationOperatingsystem < ApplicationRecord
    self.table_name = 'operatingsystems'
    self.inheritance_column = :_type_disabled
  end

  class MigrationHostgroup < ApplicationRecord
    self.table_name = 'hostgroups'
  end

  def up
    # The old Stream default occupies the name of the new Stream default.
    retire_old_stream_medium

    legacy = stock_medium('CentOS 7 mirror', 'http://mirror.centos.org/centos/$major/os/$arch')
    update_medium(legacy, 'CentOS Linux 7 Vault', 'https://vault.centos.org/centos/$major/os/$arch') if legacy

    stream = stock_medium('CentOS Stream 9 mirror', 'http://mirror.stream.centos.org/$major-stream/BaseOS/$arch/os')
    update_medium(stream, 'CentOS Stream', 'https://mirror.stream.centos.org/$major-stream/BaseOS/$arch/os') if stream
  end

  def down
    raise ActiveRecord::IrreversibleMigration
  end

  private

  def stock_medium(name, path)
    MigrationMedium.find_by(
      :name => name, :path => path, :os_family => 'Redhat',
      :boot_path => [nil, ''], :media_path => [nil, ''], :config_path => [nil, ''], :image_path => [nil, '']
    )
  end

  def retire_old_stream_medium
    medium = stock_medium('CentOS Stream', 'http://mirror.centos.org/centos/$major-stream/BaseOS/$arch/os')
    return unless medium

    os_ids = assigned_os_ids(medium.id)
    if os_ids.empty?
      execute "DELETE FROM taxable_taxonomies WHERE taxable_type = 'Medium' AND taxable_id = #{medium.id}"
      medium.delete
    elsif stream_8_only?(os_ids)
      update_medium(medium, 'CentOS Stream 8 Vault', 'https://vault.centos.org/$major-stream/BaseOS/$arch/os')
    else
      say "Leaving installation medium #{medium.name.inspect} (id #{medium.id}) for manual review because its assignments are not all CentOS Stream 8"
    end
  end

  def assigned_os_ids(medium_id)
    os_ids = connection.select_values(<<~SQL)
      SELECT operatingsystem_id FROM media_operatingsystems WHERE medium_id = #{medium_id}
      UNION
      SELECT operatingsystem_id FROM hosts WHERE medium_id = #{medium_id}
    SQL
    (os_ids + hostgroup_os_ids(medium_id)).uniq
  end

  def hostgroup_os_ids(medium_id)
    hostgroups = MigrationHostgroup.select(:id, :ancestry, :medium_id, :operatingsystem_id).index_by { |group| group.id.to_s }

    hostgroups.values.each_with_object([]) do |group, os_ids|
      # Host groups use the nearest ancestor's value when their own is unset.
      ancestors = group.ancestry.to_s.split('/').reverse.filter_map { |id| hostgroups[id] }
      lineage = [group, *ancestors]
      next unless lineage.find(&:medium_id)&.medium_id == medium_id

      os_ids << lineage.find(&:operatingsystem_id)&.operatingsystem_id
    end
  end

  def stream_8_only?(os_ids)
    systems = MigrationOperatingsystem.where(:id => os_ids).pluck(:name, :major)
    stream_names = ['CentOS_Stream', 'CentOS Stream', 'CentOSStream']
    systems.size == os_ids.size && systems.all? do |name, major|
      major == '8' && stream_names.include?(name)
    end
  end

  def update_medium(medium, name, path)
    others = MigrationMedium.where.not(:id => medium.id)
    if others.where(:name => name).or(others.where(:path => path)).exists?
      say "Leaving installation medium #{medium.name.inspect} (id #{medium.id}) for manual review because #{name.inspect} or its URL is in use"
      return
    end

    medium.update!(:name => name, :path => path)
  end
end
