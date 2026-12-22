class VersionUbuntuBootFilePaths < ActiveRecord::Migration[7.0]
  def up
    execute <<~SQL
      UPDATE media
      SET boot_path = 'https://releases.ubuntu.com/$version'
      WHERE name = 'Ubuntu mirror'
        AND path = 'http://archive.ubuntu.com/ubuntu'
        AND boot_path = 'https://releases.ubuntu.com'
    SQL
  end

  def down
    execute <<~SQL
      UPDATE media
      SET boot_path = 'https://releases.ubuntu.com'
      WHERE name = 'Ubuntu mirror'
        AND path = 'http://archive.ubuntu.com/ubuntu'
        AND boot_path = 'https://releases.ubuntu.com/$version'
    SQL
  end
end
