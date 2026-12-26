class GameSavesController < ApplicationController
  include SidebarLayout

  before_action :require_modal, only: %i[new edit]
  before_action :set_game_save, only: %i[edit update switch]

  def index
    @game_saves = Current.user.game_saves.order(:created_at)
  end

  def new
    @game_save = Current.user.game_saves.new
  end

  def create
    @game_save = Current.user.game_saves.new(game_save_params)

    if @game_save.save
      Current.user.update!(current_game_save: @game_save)
      redirect_from_modal root_path, notice: "#{@game_save.name} is ready."
    else
      render :new, status: :unprocessable_content
    end
  end

  def edit
  end

  def update
    if @game_save.update(game_save_params)
      redirect_from_modal game_saves_path, notice: "Changes saved."
    else
      render :edit, status: :unprocessable_content
    end
  end

  def switch
    Current.user.update!(current_game_save: @game_save)
    redirect_to root_path, notice: "Switched to #{@game_save.name}."
  end

  private
  def require_modal
    redirect_to game_saves_path unless turbo_frame_request?
  end

  def set_game_save
    @game_save = Current.user.game_saves.find(params[:id])
  end

  def game_save_params
    params.expect(game_save: %i[name starting_season default_rental_owner_id notes])
  end
end
