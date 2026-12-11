class AddUniqueIndexToOsDescription < ActiveRecord::Migration[7.0]
  # Match Rails' String#blank? (\A[[:space:]]*\z) so the DB agrees with the
  # model's `allow_blank` validation: empty and whitespace-only are both "blank".
  BLANK_DESCRIPTION = "description ~ '^\\s*$'".freeze

  # The title OperatingSystemNaming#set_title derives when there is no description.
  # generate_title truncates it to 255 characters to fit the title column.
  FULLNAME = "LEFT(os.name || ' ' || os.major || " \
             "CASE WHEN os.minor IS NULL OR os.minor = '' THEN '' ELSE '.' || os.minor END, 255)".freeze

  # Rows the dedup below demotes whose title came from the description they lose.
  # Left alone, such a row stays reachable through find_by_attributes' title
  # clause, and its next save derives a title that may already be taken.
  DEMOTED_WITH_DERIVED_TITLE = <<~SQL.freeze
    SELECT os.id, #{FULLNAME} AS new_title
    FROM operatingsystems os
    WHERE os.description IS NOT NULL
      AND os.title = os.description
      AND os.id NOT IN (
        SELECT MIN(id)
        FROM operatingsystems
        WHERE description IS NOT NULL
        GROUP BY description
      )
  SQL

  def up
    # Normalize blank (empty or whitespace-only) descriptions to NULL
    execute "UPDATE operatingsystems SET description = NULL WHERE #{BLANK_DESCRIPTION}"

    # Regenerating a title can collide with one already in use. Fail with a
    # readable message instead of a unique-violation on the title index.
    conflicts = select_values(<<~SQL)
      SELECT d.id || ' -> ' || d.new_title
      FROM (#{DEMOTED_WITH_DERIVED_TITLE}) d
      JOIN operatingsystems o ON o.title = d.new_title AND o.id <> d.id
    SQL
    if conflicts.any?
      raise ActiveRecord::MigrationError,
        "Cannot deduplicate operating system descriptions: #{conflicts.join(', ')} " \
        "already taken. Rename those operating systems and rerun the migration."
    end

    execute <<~SQL
      UPDATE operatingsystems AS os
      SET description = NULL, title = d.new_title
      FROM (#{DEMOTED_WITH_DERIVED_TITLE}) d
      WHERE os.id = d.id
    SQL

    # Deduplicate: keep the oldest record (lowest id) for each description,
    # NULL out the rest
    execute <<~SQL
      UPDATE operatingsystems
      SET description = NULL
      WHERE id NOT IN (
        SELECT MIN(id)
        FROM operatingsystems
        WHERE description IS NOT NULL
        GROUP BY description
      )
      AND description IS NOT NULL
    SQL

    add_index :operatingsystems, :description, unique: true,
      where: "description IS NOT NULL AND NOT (#{BLANK_DESCRIPTION})",
      name: "index_operatingsystems_on_description_unique"
  end

  def down
    remove_index :operatingsystems, name: "index_operatingsystems_on_description_unique"
  end
end
