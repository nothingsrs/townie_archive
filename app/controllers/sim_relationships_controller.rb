# Adds and changes a Sim's relationships from the Relationships card. Adding takes two steps:
# choosing the other Sim, then the kind and label. A relationship is saved from the side it was last set on.
class SimRelationshipsController < ApplicationController
  include SidebarLayout

  before_action :set_sim
  before_action :set_relationship, only: %i[edit update]
  before_action -> { redirect_to @sim unless turbo_frame_request? }, only: %i[new edit]

  def new
    @other = others.find_by(id: params[:other_sim_id])
    if @other
      @relationship = Relationship.new(sim: @sim, other_sim: @other)
    else
      @others = others.by_name
    end
  end

  def create
    @other = others.find(params[:other_sim_id])
    @relationship = Relationship.new(sim: @sim, other_sim: @other, relationship_type: RelationshipType.find_by(id: params[:relationship_type_id]))

    if @relationship.save
      redirect_from_modal sim_path(@sim), notice: "#{@other.name} is now #{@sim.first_name}'s #{@relationship.label_for(@sim).downcase}."
    else
      render :new, status: :unprocessable_content
    end
  end

  def edit
  end

  def update
    other = @relationship.other_than(@sim)
    if params[:remove].present?
      @relationship.destroy!
      return redirect_from_modal sim_path(@sim), notice: "Removed #{other.name} from #{@sim.first_name}'s relationships."
    end

    # Only labels of the same kind: a friendship can't become a romance here
    type = RelationshipType.where(kind: @relationship.kind).find_by(id: params[:relationship_type_id])
    @relationship.set_from(@sim, type) if type

    if type && @relationship.save
      redirect_from_modal sim_path(@sim), notice: "Relationship saved."
    else
      @relationship.errors.add(:base, "Choose a label") unless type
      render :edit, status: :unprocessable_content
    end
  end

  private

  def set_sim
    @sim = Sim.where(game_save: Current.user.game_saves).find(params[:sim_id])
  end

  def set_relationship
    @relationship = Relationship.involving(@sim).find(params[:id])
  end

  def others
    @sim.game_save.sims.where.not(id: @sim.id)
  end
end
