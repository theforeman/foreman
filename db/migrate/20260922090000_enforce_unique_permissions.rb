# This migration added a unique index (index_permissions_on_name) on permissions.name
# and merged any duplicate permission rows to satisfy it. It shipped in the 5.1 RC, but
# has been reverted because the merge logic could pick the wrong resource_type and
# corrupt filters/filterings for sites with legacy duplicate permissions, see #40103.
#
# Left as a no-op rather than removed, per Rails convention of never deleting a
# migration file once it has shipped.
class EnforceUniquePermissions < ActiveRecord::Migration[7.0]
  def up
  end

  def down
  end
end
