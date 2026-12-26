# "Change theme": the colors, background and title letters of the whole website, for this player
class LooksController < ApplicationController
  include SidebarLayout

  # A separate copy of the player, so a mistake doesn't show on the page behind
  before_action -> { @user = User.find(Current.user.id) }

  def edit
    redirect_to root_path unless turbo_frame_request?
  end

  def update
    if @user.update(params.expect(look: SiteLook::LOOKS.keys))
      redirect_from_modal url_from(request.referer) || root_path, notice: "Theme saved."
    else
      render :edit, status: :unprocessable_content
    end
  end
end
