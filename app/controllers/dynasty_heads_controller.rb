# Chooses a dynasty's head from its page: one of its members, or a Sim who isn't in a dynasty yet.
class DynastyHeadsController < ApplicationController
  include DynastyPopups

  def edit
    @members = @dynasty.dynasty_memberships.where.not(role: "head").includes(sim: :household).map(&:sim).sort_by { |sim| sim.name.downcase }
    @others = @dynasty.game_save.sims.without_dynasty.by_name.includes(:household)
  end

  def update
    sim = @dynasty.game_save.sims.find_by(id: params[:sim_id])
    membership = @dynasty.dynasty_memberships.find_by(sim: sim)
    membership ||= @dynasty.dynasty_memberships.build(sim: sim) if sim && sim.dynasty_membership.nil?
    return redirect_from_modal(dynasty_path(@dynasty), notice: "No Sim was chosen.") unless membership

    membership.update!(role: "head")
    redirect_from_modal dynasty_path(@dynasty), notice: "#{sim.name} is now the head of #{@dynasty.name}."
  end
end
