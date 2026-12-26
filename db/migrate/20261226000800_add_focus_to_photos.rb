# Which part of a photo shows when a frame crops it, from 0 (left or top) to 100 (right or bottom)
class AddFocusToPhotos < ActiveRecord::Migration[8.1]
  def change
    add_column :photos, :focus_x, :integer, default: 50, null: false
    add_column :photos, :focus_y, :integer, default: 50, null: false
  end
end
