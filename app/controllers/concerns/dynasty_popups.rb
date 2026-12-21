# For the pop-ups on a dynasty's page. Opening one by its address shows the dynasty instead.
module DynastyPopups
  extend ActiveSupport::Concern
  include SidebarLayout

  included do
    before_action :set_dynasty
    before_action :require_modal, if: -> { action_name.in?(%w[new edit]) }
  end

  private

  def set_dynasty
    @dynasty = Dynasty.where(game_save: Current.user.game_saves).find(params[:dynasty_id])
  end

  def require_modal
    redirect_to @dynasty unless turbo_frame_request?
  end
end
