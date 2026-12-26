module ThemesHelper
  THEMES = { "system" => "Same as my device", "light" => "Light", "dark" => "Dark" }.freeze

  # Kept in a cookie, so each device can have its own, and the sign-in pages use it too
  def current_theme
    cookies[:theme].presence_in(%w[light dark]) || "system"
  end
end
