# The film set in Del Sol Valley was called "Studio", which was easy to mix up with the Studio PBP lot.
class RenameStudio < ActiveRecord::Migration[8.1]
  def up = rename_lot("Studio", "Movie Studio")
  def down = rename_lot("Movie Studio", "Studio")

  private

  def rename_lot(old_name, new_name)
    names = "name = #{connection.quote(new_name)} WHERE name = #{connection.quote(old_name)}"
    world = "world_id IN (SELECT id FROM worlds WHERE name = 'Del Sol Valley')"

    execute "UPDATE save_lots SET #{names} AND lot_id IN (SELECT id FROM lots WHERE name = #{connection.quote(old_name)} AND #{world})"
    execute "UPDATE lots SET #{names} AND #{world}"
  end
end
