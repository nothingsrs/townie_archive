# "Change this page's look": the colors, background and title letters of one Sim's page.
class SimLooksController < ApplicationController
  include SidebarLayout

  before_action -> { @sim = Sim.where(game_save: Current.user.game_saves).find(params[:sim_id]) }
  before_action -> { redirect_to @sim unless turbo_frame_request? }, only: :edit

  def edit
  end

  def update
    if @sim.update(params.expect(sim: Sim::LOOKS.keys))
      redirect_from_modal sim_path(@sim), notice: "#{@sim.first_name}'s page has a new look."
    else
      render :edit, status: :unprocessable_content
    end
  end
end
