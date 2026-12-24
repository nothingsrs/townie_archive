# Players note where a Sim or household came from in Notes, and keep tray file links in Mods & CC
class RemoveGalleryLinks < ActiveRecord::Migration[8.1]
  def change
    remove_column :sims, :gallery_url, :string
    remove_column :households, :gallery_url, :string
  end
end
