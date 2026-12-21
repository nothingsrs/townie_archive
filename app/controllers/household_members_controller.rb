# Moves existing Sims in and out of a household.
class HouseholdMembersController < ApplicationController
  include SidebarLayout

  before_action :set_household

  def new
    return redirect_to @household unless turbo_frame_request?

    @sims = available_sims.by_name
  end

  def create
    sims = available_sims.where(id: Array.wrap(params[:sim_ids])).to_a
    Sim.transaction { sims.each { |sim| sim.update!(household: @household) } }

    notice = sims.any? ? "#{sims.map(&:name).to_sentence} added." : "No Sims were chosen."
    redirect_from_modal household_path(@household), notice: notice
  end

  def destroy
    sim = @household.sims.find(params[:id])
    sim.update!(household: nil)
    redirect_to @household, notice: "#{sim.name} removed from #{@household.name}.", status: :see_other
  end

  private

  def set_household
    @household = Household.where(game_save: Current.user.game_saves).find(params[:household_id])
  end

  def available_sims
    @household.game_save.sims.without_household
  end
end
