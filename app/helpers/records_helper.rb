# Pieces shared by the pages for one world, lot, household, club, dynasty or mod
module RecordsHelper
  PHOTO_COLORS = %w[yellow sky lilac light-pink mint].freeze
  PET_PICTURES = { "dog" => "pets/dog.png", "cat" => "pets/cat.png" }.freeze

  # The background color for a record without a photo. It stays the same for each record.
  def photo_color(record)
    PHOTO_COLORS[record.id % PHOTO_COLORS.size]
  end

  # Cut-out initials on dotted paper, shown until a record has a photo
  def initials_picture(record, color: photo_color(record))
    tag.span cutout_letters(initials(record.name).presence || "?"), class: "initials-picture paper-#{color}", aria: { hidden: true }
  end

  # A group's own photo. Until it has one, up to three of its Sims as overlapping snapshots, or its initials if it's empty.
  def group_picture(group, sims)
    return record_photo(group, :image) if group.photo
    return initials_picture(group) if sims.empty?

    tag.span class: "snapshots", aria: { hidden: true } do
      safe_join(sims.first(3).map { |sim| tag.span(sim_picture(sim), class: "snapshot") })
    end
  end

  def pet_picture(pet)
    return record_photo(pet) if pet.photo

    picture = PET_PICTURES[pet.species]
    picture ? image_tag(picture, alt: "", width: 316, height: 316, class: "pet-picture") : initials_picture(pet)
  end

  # A smaller title in cut-out letters, for pages with a look, such as "Relationships"
  def cutout_subheading(text)
    tag.h2 cutout_letters(text), class: "cutout cutout-small", aria: { label: text }
  end

  # Rows of details: facts("Size" => "20×15", "World" => link_to(...)). Rows without a value are left out.
  def facts(rows)
    tag.dl class: "facts" do
      safe_join(rows.compact.map { |name, value| tag.div(safe_join([ tag.dt(name), tag.dd(value) ])) })
    end
  end

  # "Adult, she / her"
  def sim_note(sim)
    [ sim.age.humanize, sim.pronouns&.downcase ].compact_blank.join(", ")
  end
end
