module KofiHelper
  # The Ko-fi button, in the site's own style. If Ko-fi's cup logo is saved as
  # app/assets/images/kofi/kofi-cup.png (from ko-fi.com/Manage/BrandAssets), it shows inside the button.
  def kofi_button(label = "Support on Ko-fi")
    return unless kofi_url

    logo = Rails.application.assets.load_path.find("kofi/kofi-cup.png")
    link_to kofi_url, class: "button button-secondary kofi-button", target: "_blank", rel: "noopener" do
      safe_join([ (image_tag("kofi/kofi-cup.png", alt: "", width: 22, height: 22) if logo), label ].compact)
    end
  end
end
