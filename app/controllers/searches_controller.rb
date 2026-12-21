# The search pop-up. Typing reloads only the results inside it.
class SearchesController < ApplicationController
  include SidebarLayout

  def show
    return redirect_to root_path unless turbo_frame_request?

    @search = Search.new(Current.user.open_save, params[:q])
  end
end
