# The list of a save's photos, for the "Download photos" button. The browser fetches each one straight from storage
# and makes the .zip itself, so a big save doesn't slow the website down for everyone.
class PhotoDownloadsController < ApplicationController
  FOLDERS = { "Sim" => "Sims", "Household" => "Households", "SaveLot" => "Lots", "Club" => "Clubs", "Dynasty" => "Dynasties", "Pet" => "Pets" }.freeze

  def show
    photos = Current.user.game_saves.find(params[:game_save_id]).photos.includes(:record, image_attachment: :blob).order(:id)
    used = Hash.new(0)

    render json: photos.map { |photo| { name: file_name(photo, used), url: photo.url } }
  end

  private

  # "Sims/Odessa Hartwell.jpg", then "Sims/Odessa Hartwell (2).jpg" if someone shares the name
  def file_name(photo, used)
    name = photo.record.name.gsub(%r{[/\\:*?"<>|[:cntrl:]]}, "-").sub(/\A\.+/, "").strip.presence || "Photo"
    path = "#{FOLDERS.fetch(photo.record_type)}/#{name}"
    count = used[path.downcase] += 1
    count > 1 ? "#{path} (#{count}).jpg" : "#{path}.jpg"
  end
end
