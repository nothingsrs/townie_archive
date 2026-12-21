# Adds and removes alliances and rivalries from a dynasty's page.
class DynastyRelationshipsController < ApplicationController
  include DynastyPopups

  before_action :set_kind, only: %i[new create]

  def new
    @dynasties = @dynasty.untied.sorted("name").includes(dynasty_memberships: :sim)
  end

  def create
    others = @dynasty.untied.where(id: Array.wrap(params[:dynasty_ids])).sorted("name").to_a
    DynastyRelationship.transaction { others.each { |other| DynastyRelationship.create!(dynasty: @dynasty, other: other, kind: @kind) } }

    notice = others.any? ? "#{others.map(&:name).to_sentence} added." : "No dynasties were chosen."
    redirect_from_modal dynasty_path(@dynasty), notice: notice
  end

  # The address uses the other dynasty, such as /dynasties/2/relationships/5-marlowe-line
  def destroy
    other = @dynasty.game_save.dynasties.find(params[:id])
    pair = @dynasty.relationships.find_by!("? IN (dynasty_id, other_id)", other.id)
    pair.destroy!
    redirect_to @dynasty, notice: "#{DynastyRelationship::NAMES[pair.kind].capitalize} with #{other.name} removed.", status: :see_other
  end

  private

  def set_kind
    @kind = params[:kind] == "rival" ? "rival" : "ally"
  end
end
