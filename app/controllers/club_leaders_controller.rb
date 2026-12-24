# Chooses a club's leader from its page: one of its members, or any other Sim in the save, who joins as they become leader.
class ClubLeadersController < ApplicationController
  include ClubPopups

  def edit
    @members = @club.sims.where.not(id: @club.leader_id).by_name.includes(:household)
    @others = @club.game_save.sims.where.not(id: @club.club_memberships.select(:sim_id)).by_name.includes(:household)
  end

  def update
    if params[:remove].present?
      name = @club.leader&.name
      @club.update!(leader: nil)
      return redirect_from_modal(club_path(@club), notice: name ? "#{name} no longer leads #{@club.name}. They're still a member." : "#{@club.name} has no leader.")
    end

    sim = @club.game_save.sims.find_by(id: params[:sim_id])
    return redirect_from_modal(club_path(@club), notice: "No Sim was chosen.") unless sim

    @club.update!(leader: sim)
    redirect_from_modal club_path(@club), notice: "#{sim.name} now leads #{@club.name}."
  end
end
