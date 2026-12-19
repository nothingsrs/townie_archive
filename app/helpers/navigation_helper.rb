module NavigationHelper
  # Change nil to the page's path as each section is built.
  def nav_items
    [
      [ "Dashboard", "green", root_path ],
      [ "Worlds & Lots", "teal", worlds_path ],
      [ "Households", "yellow", nil ],
      [ "Sims", "pink", nil ],
      [ "Clubs", "purple", nil ],
      [ "Dynasties", "orange", nil ]
    ]
  end

  def nav_link(label, color, path)
    icon = tag.span(class: "nav-icon", style: "background: var(--accent-#{color})")
    content = safe_join([ icon, tag.span(label, class: "sidebar-label") ])

    if path
      link_to content, path, class: "nav-link", title: label,
              aria: { current: nav_current(path) }
    else
      tag.span content, class: "nav-link nav-link-soon", title: "#{label}: coming soon"
    end
  end

  private

  # "page" on the page itself, "true" on pages inside that section.
  def nav_current(path)
    return "page" if current_page?(path)

    "true" if path != root_path && request.path.start_with?("#{path}/")
  end
end
