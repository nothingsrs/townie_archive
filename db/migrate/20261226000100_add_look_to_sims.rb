# How each Sim's own page looks. The choices are in Sim::LOOKS.
class AddLookToSims < ActiveRecord::Migration[8.1]
  def change
    add_column :sims, :look_colors, :string, default: "standard", null: false
    add_column :sims, :look_background, :string, default: "dots", null: false
    add_column :sims, :look_letters, :string, default: "cutout", null: false
  end
end
