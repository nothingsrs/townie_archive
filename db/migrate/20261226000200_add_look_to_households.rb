# Households' pages can have their own look too. Highlighter is now the standard title style, and cut-out letters are a choice.
class AddLookToHouseholds < ActiveRecord::Migration[8.1]
  def up
    add_column :households, :look_colors, :string, default: "standard", null: false
    add_column :households, :look_background, :string, default: "dots", null: false
    add_column :households, :look_letters, :string, default: "highlighter", null: false

    change_column_default :sims, :look_letters, from: "cutout", to: "highlighter"
    execute <<~SQL
      UPDATE sims SET look_letters = 'highlighter'
      WHERE look_letters = 'cutout' AND look_colors = 'standard' AND look_background = 'dots'
    SQL
  end

  def down
    change_column_default :sims, :look_letters, from: "highlighter", to: "cutout"
    execute "UPDATE sims SET look_letters = 'cutout' WHERE look_letters = 'highlighter'"
    remove_columns :households, :look_colors, :look_background, :look_letters
  end
end
