module SmallBusinessesHelper
  # "Bargain Bend, Willow Creek"
  def business_place(business)
    return "#{business.lot.name}, #{business.lot.world.name}" if business.lot

    business.location_home? ? "No home yet" : "No lot yet"
  end

  # "Boutique, Crick Cabana, Willow Creek" with a link to the lot, or "Boutique, no home yet"
  def business_note(business)
    place = business.lot ? link_to(business_place(business), business.lot) : business_place(business)
    return place unless business.kind

    safe_join([ business.kind, business.lot ? place : place.downcase_first ], ", ")
  end

  # Free venues, grouped by world
  def venue_options(business)
    venues = business.game_save.save_lots.free_venues_for(business).includes(lot: %i[world neighbourhood])
                     .sort_by { |save_lot| [ save_lot.world.name, save_lot.name ] }
                     .group_by { |save_lot| save_lot.world.name }

    grouped_options_for_select(
      venues.transform_values { |lots| lots.map { |save_lot| [ "#{save_lot.name} (#{lot_location(save_lot)})", save_lot.id ] } },
      business.save_lot_id
    )
  end
end
