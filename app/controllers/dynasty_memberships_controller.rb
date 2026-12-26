# Adds and removes members from a dynasty's page, and changes their roles.
class DynastyMembershipsController < ApplicationController
  include DynastyPopups

  before_action :set_membership, only: %i[edit update destroy]

  def new
    @sims = available_sims.by_name.includes(:household)
  end

  def create
    sims = available_sims.where(id: Array.wrap(params[:sim_ids])).to_a
    DynastyMembership.transaction { sims.each { |sim| @dynasty.dynasty_memberships.create!(sim: sim) } }

    notice = sims.any? ? "#{sims.map(&:name).to_sentence} added." : "No Sims were chosen."
    redirect_from_modal dynasty_path(@dynasty), notice: notice
  end

  def edit
  end

  def update
    if @membership.update(params.expect(dynasty_membership: %i[role]))
      redirect_from_modal return_path, notice: "Changes saved."
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    if @membership.role_head?
      return redirect_to @dynasty, alert: "Choose another head before removing this one.", status: :see_other
    end

    @membership.destroy!
    redirect_to return_path, notice: "#{@membership.sim.name} removed from #{@dynasty.name}.", status: :see_other
  end

  private

  # Roles can be changed from the dynasty's page or the Sim's
  def return_path
    params[:from] == "sim" ? sim_path(@membership.sim) : dynasty_path(@dynasty)
  end

  def set_membership
    @membership = @dynasty.dynasty_memberships.find_by!(sim_id: params[:id].to_i)
  end

  def available_sims
    @dynasty.game_save.sims.without_dynasty
  end
end
