module NavigationHelper
  # The name, the picture in app/assets/images/nav, and the page
  def nav_items
    [
      [ "Dashboard", "dashboard", root_path ],
      [ "Worlds & Lots", "worlds", worlds_path ],
      [ "Households", "households", households_path ],
      [ "Sims", "sims", sims_path ],
      [ "Clubs", "clubs", clubs_path ],
      [ "Dynasties", "dynasties", dynasties_path ],
      [ "Mods & CC", "mods", mods_path ]
    ]
  end

  def nav_link(label, picture, path)
    icon = image_tag("nav/#{picture}.png", alt: "", width: 28, height: 28, class: "nav-icon")
    link_to safe_join([ icon, tag.span(label) ]), path, class: "nav-link", aria: { current: nav_current(path) }
  end

  private

  # "page" on the page itself, "true" on pages inside that section.
  def nav_current(path)
    return "page" if current_page?(path)

    return "true" if path == worlds_path && controller_name == "save_lots"

    "true" if path != root_path && request.path.start_with?("#{path}/")
  end
end
