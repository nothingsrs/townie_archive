# The little 88 by 31 buttons. Their pictures are in public/buttons instead of with the other pictures, because other
# people's pages point to them, so their addresses can never change. To redraw one, add it under a new name.
module SiteButtonsHelper
  SITE_BUTTONS = {
    "townie-archive" => [ Site::NAME, Site::URL ],
    "mods-welcome" => [ "Mods welcome", Site::URL ],
    "forever-save" => [ "Forever save", Site::URL ],
    "nothing-serious" => [ Site::MAKER, Site::MAKER_URL ]
  }.freeze

  def site_buttons
    SITE_BUTTONS.map do |file, (words, address)|
      picture = "/buttons/#{file}.png"
      { file: file, words: words, picture: picture, code: button_code(words, address, picture) }
    end
  end

  private

  # What people paste into their own page. It always has the live website's address, even when copied somewhere else.
  def button_code(words, address, picture)
    %(<a href="#{address}"><img src="#{Site::URL}#{picture}" alt="#{words}" width="88" height="31"></a>)
  end
end
