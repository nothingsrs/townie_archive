# "Change theme". The styles are in looks.css.
module LooksHelper
  STANDARD = SiteLook::LOOKS.transform_values { |choices| choices.keys.first }.freeze

  # data-colors, data-background and data-letters for the page and the picker. Visitors get the standard look.
  def look_data(user = (Current.user if authenticated?))
    STANDARD.to_h { |part, standard| [ part.to_s.delete_prefix("look_").to_sym, user ? user[part] : standard ] }
  end
end
