# The pop-up with a dashboard list in full, from a card's "Show all" link
class DashboardBreakdownsController < ApplicationController
  include SidebarLayout

  def show
    @key = params[:list]
    raise ActiveRecord::RecordNotFound unless Dashboard::BREAKDOWNS.key?(@key)
    return redirect_to root_path unless turbo_frame_request?

    @dashboard = Dashboard.new(Current.user.open_save)
    @title, _, @noun, @color = Dashboard::BREAKDOWNS[@key]
  end
end
