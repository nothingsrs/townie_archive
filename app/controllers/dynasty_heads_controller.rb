# Chooses a dynasty's head or heir from its page. The route says which:
# one of its members, or a Sim who isn't in a dynasty yet.
class DynastyHeadsController < ApplicationController
  include DynastyPopups

  before_action -> { @role = params[:role] }

  def edit
    @members = @dynasty.dynasty_memberships.where.not(role: [ "head", @role ]).includes(sim: :household).map(&:sim).sort_by { |sim| sim.name.downcase }
    @others = @dynasty.game_save.sims.without_dynasty.by_name.includes(:household)
  end

  def update
    sim = @dynasty.game_save.sims.find_by(id: params[:sim_id])
    membership = @dynasty.dynasty_memberships.find_by(sim: sim)
    membership ||= @dynasty.dynasty_memberships.build(sim: sim) if sim && sim.dynasty_membership.nil?
    return redirect_from_modal(dynasty_path(@dynasty), notice: "No Sim was chosen.") unless membership
    return redirect_from_modal(dynasty_path(@dynasty), notice: "Choose another head first, then make #{sim.name} the heir.") if @role == "heir" && membership.role_head?

    membership.update!(role: @role)
    redirect_from_modal dynasty_path(@dynasty), notice: "#{sim.name} is now the #{@role} of #{@dynasty.name}."
  end
end
