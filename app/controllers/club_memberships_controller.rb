# Adds and removes members from a club's page.
class ClubMembershipsController < ApplicationController
  include ClubPopups

  def new
    @sims = available_sims.by_name.includes(:household, :career)
  end

  def create
    sims = available_sims.where(id: Array.wrap(params[:sim_ids])).to_a
    ClubMembership.transaction { sims.each { |sim| @club.club_memberships.create!(sim: sim) } }

    notice = sims.any? ? "#{sims.map(&:name).to_sentence} added." : "No Sims were chosen."
    redirect_from_modal club_path(@club), notice: notice
  end

  def destroy
    membership = @club.club_memberships.find_by!(sim_id: params[:id].to_i)
    return redirect_to @club, alert: "Choose another leader before removing this one.", status: :see_other if membership.leader?

    membership.destroy!
    redirect_to @club, notice: "#{membership.sim.name} removed from #{@club.name}.", status: :see_other
  end

  private

  def available_sims
    @club.game_save.sims.where.not(id: @club.club_memberships.select(:sim_id))
  end
end
