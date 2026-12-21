# Deleting a save, with a pop-up that explains what goes with it. A player always keeps at least one.
class GameSaveDeletionsController < ApplicationController
  include SidebarLayout

  before_action do
    @game_save = Current.user.game_saves.find(params[:game_save_id])
    @only_save = Current.user.game_saves.one?
  end

  def new
    redirect_to game_saves_path unless turbo_frame_request?
  end

  def create
    return render :new, status: :unprocessable_content if @only_save

    unless params[:confirmation].to_s.strip == "DELETE"
      @problem = "Type DELETE in capital letters to confirm."
      return render :new, status: :unprocessable_content
    end

    @game_save.destroy!
    redirect_from_modal game_saves_path, notice: "#{@game_save.name} deleted."
  end
end
