# Remembers light or dark mode on this device. theme_controller.js changes the colors right away,
# so there's nothing to send back.
class ThemesController < ApplicationController
  def update
    if params[:theme].in?(%w[light dark])
      cookies.permanent[:theme] = { value: params[:theme], httponly: true, same_site: :lax }
    else
      cookies.delete(:theme) # follow the device's own setting
    end
    head :no_content
  end
end
