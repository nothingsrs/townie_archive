# Adds a Sim to a dynasty from the Sim's own page.
class SimDynastiesController < ApplicationController
  include SidebarLayout

  before_action :set_sim

  def new
    return redirect_to @sim if @sim.dynasty || !turbo_frame_request?

    @dynasties = @sim.game_save.dynasties.sorted("name")
  end

  def create
    dynasty = @sim.game_save.dynasties.find(params[:dynasty_id])
    membership = dynasty.dynasty_memberships.new(sim: @sim)

    notice = membership.save ? "#{@sim.name} joined #{dynasty.name}." : "#{@sim.name} is already in a dynasty."
    redirect_from_modal sim_path(@sim), notice: notice
  end

  private

  def set_sim
    @sim = Sim.where(game_save: Current.user.game_saves).find(params[:sim_id])
  end
end
