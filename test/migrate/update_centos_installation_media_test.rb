require 'test_helper'
require 'seed_helper'
require Rails.root.join('db/migrate/20261222144200_update_centos_installation_media.rb')

class UpdateCentosInstallationMediaTest < ActiveSupport::TestCase
  let(:migration) { UpdateCentosInstallationMedia.new }

  setup do
    @legacy = FactoryBot.create(:medium, :name => 'CentOS 7 mirror', :path => 'http://mirror.centos.org/centos/$major/os/$arch')
    @stream = FactoryBot.create(:medium, :name => 'CentOS Stream 9 mirror', :path => 'http://mirror.stream.centos.org/$major-stream/BaseOS/$arch/os')
    @old_stream = FactoryBot.create(:medium, :name => 'CentOS Stream', :path => 'http://mirror.centos.org/centos/$major-stream/BaseOS/$arch/os')
  end

  test 'updates both defaults in place and removes the unused stock Stream medium before reseeding' do
    os = FactoryBot.create(:operatingsystem, :name => 'CentOS_Stream', :major => '9')
    @stream.operatingsystems << os
    hostgroup = FactoryBot.create(:hostgroup, :operatingsystem => os, :medium => @stream)
    host = FactoryBot.create(:host)
    host.update_columns(:medium_id => @legacy.id)
    location_ids = @stream.location_ids
    organization_ids = @stream.organization_ids

    migration.up

    assert_equal 'CentOS Linux 7 Vault', @legacy.reload.name
    assert_equal 'https://vault.centos.org/centos/$major/os/$arch', @legacy.path
    assert_equal 'CentOS Stream', @stream.reload.name
    assert_equal 'https://mirror.stream.centos.org/$major-stream/BaseOS/$arch/os', @stream.path
    assert_equal @legacy.id, host.reload.medium_id
    assert_equal @stream.id, hostgroup.reload.medium_id
    assert_equal [os.id], @stream.operatingsystem_ids
    assert_equal location_ids, @stream.location_ids
    assert_equal organization_ids, @stream.organization_ids
    refute Medium.unscoped.exists?(@old_stream.id)
    refute TaxableTaxonomy.exists?(:taxable_type => 'Medium', :taxable_id => @old_stream.id)

    assert_no_difference -> { Medium.unscoped.where('name LIKE ?', 'CentOS%').count } do
      as_admin { load Rails.root.join('db/seeds.d/100-installation_media.rb') }
      migration.up
    end
  end

  test 'moves a Stream 8 medium to Vault and keeps its assignments' do
    os = FactoryBot.create(:operatingsystem, :name => 'CentOS_Stream', :major => '8')
    @old_stream.operatingsystems << os
    parent = FactoryBot.create(:hostgroup, :operatingsystem => os)
    hostgroup = FactoryBot.create(:hostgroup, :parent => parent, :medium => @old_stream)
    host = FactoryBot.create(:host)
    host.update_columns(:operatingsystem_id => os.id, :medium_id => @old_stream.id)

    migration.up

    assert_equal 'CentOS Stream 8 Vault', @old_stream.reload.name
    assert_equal 'https://vault.centos.org/$major-stream/BaseOS/$arch/os', @old_stream.path
    assert_equal [os.id], @old_stream.operatingsystem_ids
    assert_equal @old_stream.id, hostgroup.reload.medium_id
    assert_equal @old_stream.id, host.reload.medium_id
    assert_equal 'CentOS Stream', @stream.reload.name
  end

  test 'preserves the obsolete medium when a child host group inherits it for a different operating system' do
    stream_8 = FactoryBot.create(:operatingsystem, :name => 'CentOS_Stream', :major => '8')
    stream_9 = FactoryBot.create(:operatingsystem, :name => 'CentOS_Stream', :major => '9')
    parent = FactoryBot.create(:hostgroup, :operatingsystem => stream_8, :medium => @old_stream)
    FactoryBot.create(:hostgroup, :parent => parent, :operatingsystem => stream_9)

    migration.up

    assert_equal 'CentOS Stream', @old_stream.reload.name
    assert_equal 'http://mirror.centos.org/centos/$major-stream/BaseOS/$arch/os', @old_stream.path
    assert_equal 'CentOS Stream 9 mirror', @stream.reload.name
  end

  test 'preserves a configured medium whose name already matches the new default' do
    @old_stream.update!(:boot_path => 'https://example.com/centos/boot')

    migration.up

    assert_equal 'http://mirror.centos.org/centos/$major-stream/BaseOS/$arch/os', @old_stream.reload.path
    assert_equal 'https://example.com/centos/boot', @old_stream.boot_path
    assert_equal 'CentOS Stream 9 mirror', @stream.reload.name
    assert_equal 'CentOS Linux 7 Vault', @legacy.reload.name
  end

  test 'preserves the obsolete medium when an assignment has an unknown or different operating system' do
    os = FactoryBot.create(:operatingsystem, :name => 'CentOS_Stream', :major => '8')
    @old_stream.operatingsystems << os
    hostgroup = FactoryBot.create(:hostgroup, :medium => @old_stream)

    migration.up

    assert_equal 'CentOS Stream', @old_stream.reload.name
    assert_equal 'http://mirror.centos.org/centos/$major-stream/BaseOS/$arch/os', @old_stream.path
    assert_equal @old_stream.id, hostgroup.reload.medium_id
    assert_equal 'CentOS Stream 9 mirror', @stream.reload.name
  end

  test 'preserves a user-created medium at the destination URL' do
    custom = FactoryBot.create(:medium, :name => 'My CentOS Stream mirror', :path => 'https://mirror.stream.centos.org/$major-stream/BaseOS/$arch/os')

    migration.up
    as_admin { load Rails.root.join('db/seeds.d/100-installation_media.rb') }

    assert_equal 'CentOS Stream 9 mirror', @stream.reload.name
    assert_equal 'My CentOS Stream mirror', custom.reload.name
    refute Medium.unscoped.exists?(:name => 'CentOS Stream')
  end
end
