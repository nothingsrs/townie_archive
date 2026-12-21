# For the pop-ups on a club's page. Opening one by its address shows the club instead.
module ClubPopups
  extend ActiveSupport::Concern
  include SidebarLayout

  included do
    before_action :set_club
    before_action :require_modal, if: -> { action_name.in?(%w[new edit]) }
  end

  private

  def set_club
    @club = Club.where(game_save: Current.user.game_saves).find(params[:club_id])
  end

  def require_modal
    redirect_to @club unless turbo_frame_request?
  end
end
