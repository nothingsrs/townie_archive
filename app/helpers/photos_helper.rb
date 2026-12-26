# Players' own photos, and what shows until there is one
module PhotosHelper
  # A record's photo, or nothing. Use :small in lists and :image for the big one at the top of a page.
  def record_photo(record, size = :small)
    return unless record.photo

    image_tag record.photo.url(size), alt: (size == :image ? "Photo of #{record.name}" : ""), class: "photo-picture", style: focus(record.photo),
              loading: ("lazy" if size == :small), decoding: "async"
  end

  # Which part shows when a frame crops the photo. The middle needs nothing extra.
  def focus(photo)
    "object-position: #{photo.focus_x}% #{photo.focus_y}%" unless [ photo.focus_x, photo.focus_y ] == [ 50, 50 ]
  end

  def sim_picture(sim) = record_photo(sim) || initials_picture(sim)

  def lot_picture(save_lot)
    record_photo(save_lot) || image_tag("worlds/newcrest.webp", alt: "", width: 104, height: 80)
  end

  # What's under the big photo: the player's words or the usual ones, or a button until there's a photo
  def photo_caption(record, usual)
    return record.photo.caption || usual if record.photo
    return usual unless Photo.on?

    link_to "Add a photo", edit_photo_path(photo_address(record)), class: "button button-yellow", data: { turbo_frame: "modal" }
  end

  # { kind: "sim", record_id: 12 }
  def photo_address(record) = { kind: Photo.kind_of(record), record_id: record.id }
end
