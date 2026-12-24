# Two Sims in the same save. other_sim is sim's relationship_type: "Mira is Odessa's Granddaughter".
# From other_sim's side, the label is the type's reverse. A pair has at most one of each kind (family, friendship, romance).
class Relationship < ApplicationRecord
  belongs_to :sim
  belongs_to :other_sim, class_name: "Sim"
  belongs_to :relationship_type

  validate :two_sims_in_one_save
  validate :one_of_each_kind
  validate :ages_allowed

  scope :involving, ->(sim) { where(sim: sim).or(where(other_sim: sim)) }
  scope :between, ->(one, two) { where(sim: one, other_sim: two).or(where(sim: two, other_sim: one)) }

  delegate :kind, to: :relationship_type

  def other_than(viewer) = sim_id == viewer.id ? other_sim : sim

  # The label as seen from viewer's page
  def type_for(viewer) = sim_id == viewer.id ? relationship_type : relationship_type.reverse
  def label_for(viewer) = type_for(viewer).label_for(other_than(viewer))

  # Saves the relationship from viewer's side, so the chosen label reads "other is viewer's ___"
  def set_from(viewer, type)
    other = other_than(viewer)
    assign_attributes(sim: viewer, other_sim: other, relationship_type: type)
  end

  # A reminder when the game's ages don't allow the label, such as a teen Spouse. Saved anyway, for mods.
  def age_warning
    misfits = [ sim, other_sim ].reject { |each| relationship_type.fits?(each.age) }
    return if misfits.empty?

    "#{relationship_type.name} isn't a relationship for #{misfits.map(&:age_plural).uniq.to_sentence} in the game (#{sim.first_name} and #{other_sim.first_name})."
  end

  private

  def two_sims_in_one_save
    return unless sim && other_sim

    errors.add(:base, "A Sim can't have a relationship with themselves") if sim == other_sim
    errors.add(:base, "Both Sims must be in the same save") if sim.game_save_id != other_sim.game_save_id
  end

  def one_of_each_kind
    return unless sim && other_sim && relationship_type

    taken = Relationship.between(sim, other_sim).where.not(id: id).joins(:relationship_type)
                        .exists?(relationship_types: { kind: kind })
    errors.add(:base, "#{other_sim.first_name} and #{sim.first_name} already have a #{kind} relationship. Change that one instead.") if taken
  end

  def ages_allowed
    return unless sim && other_sim && relationship_type
    return if relationship_type.allowed_between?(sim, other_sim)

    errors.add(:base, "Romance isn't available for children, or between a teen and an adult")
  end
end
