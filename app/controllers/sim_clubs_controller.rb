# Adds a Sim to clubs from the Sim's own page.
class SimClubsController < ApplicationController
  include SidebarLayout

  before_action :set_sim

  def new
    return redirect_to @sim unless turbo_frame_request?

    @clubs = available_clubs.sorted("name")
  end

  def create
    clubs = available_clubs.where(id: Array.wrap(params[:club_ids])).to_a
    ClubMembership.transaction { clubs.each { |club| club.club_memberships.create!(sim: @sim) } }

    notice = clubs.any? ? "#{@sim.name} joined #{clubs.map(&:name).to_sentence}." : "No clubs were chosen."
    redirect_from_modal sim_path(@sim), notice: notice
  end

  private

  def set_sim
    @sim = Sim.where(game_save: Current.user.game_saves).find(params[:sim_id])
  end

  def available_clubs
    @sim.game_save.clubs.where.not(id: @sim.club_memberships.select(:club_id))
  end
end
