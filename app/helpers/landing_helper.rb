module LandingHelper
  LANDING_TITLE = "Townie Archive · A free tracker for your Sims 4 saves"
  LANDING_DESCRIPTION = "Keep track of your Sims 4 households, Sims, lots, clubs, dynasties, and the mods and CC each save needs. " \
                        "Free, with no ads, in your browser. Nothing to install."

  # The three newest things on the Updates page, for the What's new box. When you add an update there, add it here too.
  WHATS_NEW = [
    [Date.new(2026, 12, 26), "More themes", "New colors, backgrounds and letters, and a banner to match."],
    [ Date.new(2026, 12, 25), "A new look", "Photos, themes and a guestbook." ],
    [ Date.new(2026, 12, 24), "#{Site::NAME} is live", "Track your saves, import a spreadsheet, export a backup." ],
    [ Date.new(2026, 12, 24), "Bigger dashboard", "New cards for traits, skills, businesses and rentals." ]
  ].freeze

  COMING_UP = [ "Story progression and a gameplay diary", "A second part-time job", "A second degree", "Sign in with Google" ].freeze

  # The "new!" sticker comes off after a month
  def fresh_update?(date) = date > 30.days.ago.to_date

  # Set Site::KOFI_URL once the Ko-fi page exists. Until then, Ko-fi buttons and the blurb stay hidden.
  def kofi_url
    Site.const_defined?(:KOFI_URL) ? Site::KOFI_URL.presence : nil
  end

  # Details for search engines and AI tools: what this website is, in a form they read directly
  def landing_structured_data
    {
      "@context": "https://schema.org",
      "@type": "WebApplication",
      name: Site::NAME,
      url: root_url,
      description: LANDING_DESCRIPTION,
      applicationCategory: "GameApplication",
      operatingSystem: "Any (runs in a web browser)",
      offers: { "@type": "Offer", price: "0", priceCurrency: "USD" },
      creator: { "@type": "Organization", name: Site::MAKER, url: Site::MAKER_URL }
    }.to_json
  end
end
