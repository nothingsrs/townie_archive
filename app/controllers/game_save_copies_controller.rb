class GameSaveCopiesController < ApplicationController
  include SidebarLayout

  before_action -> { @original = Current.user.game_saves.find(params[:game_save_id]) }

  def new
    return redirect_to game_saves_path unless turbo_frame_request?

    @copy = SaveCopy.new(@original)
  end

  def create
    @copy = SaveCopy.new(@original, name: params[:name].to_s, parts: Array.wrap(params[:parts]))

    if @copy.save
      Current.user.update!(current_game_save: @copy.game_save)
      redirect_from_modal root_path, notice: "#{@copy.game_save.name} is ready."
    else
      render :new, status: :unprocessable_content
    end
  end
end
