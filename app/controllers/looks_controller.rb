# "Change this page's look": the colors, background and title letters of one Sim's or household's page.
class LooksController < ApplicationController
  include SidebarLayout

  before_action :set_record
  before_action -> { redirect_to @record unless turbo_frame_request? }, only: :edit

  def edit
  end

  def update
    if @record.update(params.expect(look: PageLook::LOOKS.keys))
      redirect_from_modal polymorphic_path(@record), notice: "#{helpers.short_name(@record)}'s page has a new look."
    else
      render :edit, status: :unprocessable_content
    end
  end

  private

  def set_record
    model, id = params[:sim_id] ? [ Sim, params[:sim_id] ] : [ Household, params[:household_id] ]
    @record = model.where(game_save: Current.user.game_saves).find(id)
  end
end
