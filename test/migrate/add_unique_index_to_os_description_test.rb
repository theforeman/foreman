require 'test_helper'
require Rails.root.join('db/migrate/20261001184900_add_unique_index_to_os_description.rb')

class AddUniqueIndexToOsDescriptionTest < ActiveSupport::TestCase
  INDEX_NAME = 'index_operatingsystems_on_description_unique'

  let(:migration) { AddUniqueIndexToOsDescription.new }

  setup do
    migrate_down if index_exists?
  end

  context 'up' do
    test 'adds the unique index' do
      migrate_up

      assert index_exists?
    end

    test 'normalizes blank descriptions to NULL' do
      os = Operatingsystem.create!(:name => 'BlankDesc', :major => '1', :minor => '0')
      os.update_column(:description, '')

      migrate_up

      assert_nil os.reload.description
    end

    test 'normalizes whitespace-only descriptions to NULL' do
      os = Operatingsystem.create!(:name => 'WsDesc', :major => '1', :minor => '0')
      os.update_column(:description, "  \t ")

      migrate_up

      assert_nil os.reload.description
    end

    test 'deduplicates descriptions keeping the oldest' do
      older = Operatingsystem.create!(:name => 'Older', :major => '1', :minor => '0', :description => 'Duplicate Desc')
      newer = Operatingsystem.create!(:name => 'Newer', :major => '2', :minor => '0')
      newer.update_column(:description, 'Duplicate Desc')

      migrate_up

      assert_equal 'Duplicate Desc', older.reload.description
      assert_nil newer.reload.description
    end

    test 'regenerates the title of a row that loses its description' do
      keeper = Operatingsystem.create!(:name => 'TitleKeeper', :major => '1', :minor => '0')
      loser = Operatingsystem.create!(:name => 'TitleLoser', :major => '2', :minor => '0',
        :description => 'Shared Title Desc')
      keeper.update_column(:description, 'Shared Title Desc')

      assert_equal 'Shared Title Desc', loser.title

      migrate_up

      loser.reload
      assert_nil loser.description
      assert_equal 'TitleLoser 2.0', loser.title
      refute Operatingsystem.exists?(:title => 'Shared Title Desc', :description => nil)
    end

    test 'truncates a regenerated title to the column length' do
      long_name = 'N' * 253
      keeper = Operatingsystem.create!(:name => 'TruncKeeper', :major => '1', :minor => '0')
      loser = Operatingsystem.create!(:name => long_name, :major => '1', :minor => '0',
        :description => 'Trunc Desc')
      keeper.update_column(:description, 'Trunc Desc')

      migrate_up

      loser.reload
      assert_nil loser.description
      assert_equal "#{long_name} 1", loser.title
      assert_equal Operatingsystem.columns_hash['title'].limit, loser.title.length
    end

    test 'refuses a truncated title that is already taken' do
      long_name = 'N' * 253
      taken_title = "#{long_name} 1"
      Operatingsystem.create!(:name => 'TruncTitleHolder', :major => '9', :minor => '0',
        :description => taken_title)
      keeper = Operatingsystem.create!(:name => 'TruncTitleKeeper', :major => '1', :minor => '0')
      loser = Operatingsystem.create!(:name => long_name, :major => '1', :minor => '0',
        :description => 'Trunc Coll Desc')
      keeper.update_column(:description, 'Trunc Coll Desc')

      error = assert_raises(ActiveRecord::MigrationError) { migrate_up }
      assert_match(/#{loser.id} -> #{Regexp.escape(taken_title)} already taken/, error.message)
      assert_equal 'Trunc Coll Desc', loser.reload.description
    end

    test 'leaves a title alone when it was not derived from the description' do
      keeper = Operatingsystem.create!(:name => 'PlainKeeper', :major => '1', :minor => '0')
      loser = Operatingsystem.create!(:name => 'PlainLoser', :major => '2', :minor => '0')
      loser.update_column(:description, 'Plain Desc')
      keeper.update_column(:description, 'Plain Desc')

      migrate_up

      assert_nil loser.reload.description
      assert_equal 'PlainLoser 2.0', loser.title
    end

    test 'refuses to regenerate a title that is already taken' do
      keeper = Operatingsystem.create!(:name => 'CollKeeper', :major => '1', :minor => '0')
      loser = Operatingsystem.create!(:name => 'CollLoser', :major => '2', :minor => '0',
        :description => 'Coll Desc')
      Operatingsystem.create!(:name => 'Other', :major => '9', :minor => '0',
        :description => 'CollLoser 2.0')
      keeper.update_column(:description, 'Coll Desc')

      error = assert_raises(ActiveRecord::MigrationError) { migrate_up }
      assert_match(/CollLoser 2\.0 already taken/, error.message)
      assert_equal 'Coll Desc', loser.reload.description
    end

    test 'rejects duplicate descriptions once the index is in place' do
      Operatingsystem.create!(:name => 'First', :major => '1', :minor => '0', :description => 'Unique Desc')
      migrate_up

      assert_raises(ActiveRecord::RecordNotUnique) do
        Operatingsystem.connection.execute(
          "INSERT INTO operatingsystems (name, major, minor, description, title, type) " \
          "VALUES ('Second', '2', '0', 'Unique Desc', 'Second 2', 'Operatingsystem')"
        )
      end
    end

    test 'allows multiple NULL descriptions' do
      Operatingsystem.create!(:name => 'NoDesc1', :major => '1', :minor => '0')
      Operatingsystem.create!(:name => 'NoDesc2', :major => '2', :minor => '0')
      migrate_up

      assert_nothing_raised do
        Operatingsystem.connection.execute(
          "INSERT INTO operatingsystems (name, major, minor, description, title, type) " \
          "VALUES ('NoDesc3', '3', '0', NULL, 'NoDesc3 3', 'Operatingsystem')"
        )
      end
    end

    test 'index treats whitespace-only descriptions as blank and does not enforce uniqueness' do
      migrate_up

      # Write whitespace-only descriptions directly, bypassing the model's strip
      # callback, to prove the index predicate (not just the one-time cleanup)
      # excludes them the same way Rails' allow_blank does.
      assert_nothing_raised do
        Operatingsystem.connection.execute(
          "INSERT INTO operatingsystems (name, major, minor, description, title, type) " \
          "VALUES ('Ws1', '1', '0', '   ', 'Ws1 1', 'Operatingsystem'), " \
          "('Ws2', '2', '0', '   ', 'Ws2 2', 'Operatingsystem')"
        )
      end
    end
  end

  context 'down' do
    test 'removes the index' do
      migrate_up
      assert index_exists?

      migrate_down

      refute index_exists?
    end
  end

  private

  def migrate_up
    migration.suppress_messages { migration.up }
  end

  def migrate_down
    migration.suppress_messages { migration.down }
  end

  def index_exists?
    ActiveRecord::Base.connection.index_name_exists?(:operatingsystems, INDEX_NAME)
  end
end
