module PagesHelper
  # Every page in this group, for the footer
  def info_pages
    { "About" => about_path, "Updates" => updates_path, "Help" => help_path, "Terms" => terms_path, "Privacy" => privacy_path }
  end

  def maker_link
    link_to_if Site::MAKER_URL, Site::MAKER, Site::MAKER_URL
  end

  def contact_email
    Site::EMAIL ? mail_to(Site::EMAIL) : tag.mark("[contact email]")
  end

  def hosting_company
    Site::HOST || tag.mark("[hosting company]")
  end
end
