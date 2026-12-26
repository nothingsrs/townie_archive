# One look for the whole website, instead of one for each Sim's and household's page. The choices are in SiteLook::LOOKS.
class MoveLooksToUsers < ActiveRecord::Migration[8.1]
  LOOKS = { look_colors: "standard", look_background: "dots", look_letters: "highlighter" }.freeze

  def change
    LOOKS.each do |column, standard|
      add_column :users, column, :string, default: standard, null: false
      remove_column :sims, column, :string, default: standard, null: false
      remove_column :households, column, :string, default: standard, null: false
    end
  end
end
