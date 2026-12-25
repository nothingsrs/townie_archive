module LandingHelper
  LANDING_TITLE = "Townie Archive · A free tracker for your Sims 4 saves"
  LANDING_DESCRIPTION = "Keep track of your Sims 4 households, Sims, lots, clubs, dynasties, and the mods and CC each save needs. " \
                        "Free, with no ads, in your browser. Nothing to install."

  # Set Site::KOFI_URL once the Ko-fi page exists. Until then, Ko-fi buttons and the blurb stay hidden.
  def kofi_url
    Site.const_defined?(:KOFI_URL) ? Site::KOFI_URL.presence : nil
  end

  # A snapshot exported from Figma, or a plain placeholder until the image is added to app/assets/images/landing
  def landing_snapshot(file, alt)
    path = "landing/#{file}"
    if Rails.application.assets.load_path.find(path)
      image_tag path, alt: alt, loading: "eager", decoding: "async"
    else
      tag.div(alt, class: "snapshot-missing", role: "img", aria: { label: alt })
    end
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
