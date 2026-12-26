# Changes one card of a Sim's page from its own pop-up: the basics, university, household, notes, traits or skills.
class SimSectionsController < ApplicationController
  include SidebarLayout

  SECTIONS = {
    "basics" => %i[age life_state pronouns career_id occupation school_activity_id aspiration_id],
    "university" => %i[university_status university degree_id distinguished honors school_activity_id],
    "household" => %i[household_choice new_household_name],
    "notes" => %i[notes],
    "traits" => [ trait_ids: [] ],
    "skills" => []
  }.freeze
  TITLES = { "basics" => "Change the basics", "university" => "Change university",
             "household" => "Change household", "notes" => "Change notes",
             "traits" => "Change traits", "skills" => "Change skills" }.freeze
  NOTICES = { "basics" => "Changes saved.", "university" => "University saved.",
              "household" => "Household saved.", "notes" => "Notes saved.",
              "traits" => "Traits saved.", "skills" => "Skills saved." }.freeze

  before_action :set_sim
  before_action -> { redirect_to @sim unless turbo_frame_request? }, only: :edit

  def edit
  end

  def update
    return if clashing_traits?
    return save_skills if @section == "skills"

    if @sim.update(params.expect(sim: SECTIONS[@section]))
      redirect_from_modal sim_path(@sim), notice: NOTICES[@section]
    else
      render :edit, status: :unprocessable_content
    end
  end

  private

  # Skills come as { skill_id => level }, with a blank level for skills the Sim doesn't have
  def save_skills
    levels = params.fetch(:skill_levels, {}).permit(*Skill.ids.map(&:to_s)).to_h
    if @sim.set_skill_levels(levels)
      redirect_from_modal sim_path(@sim), notice: NOTICES["skills"]
    else
      @skill_levels = levels.to_h { |id, level| [ id.to_i, level.presence&.to_i ] }
      render :edit, status: :unprocessable_content
    end
  end

  # Traits are saved as soon as they're set, so conflicts are caught before that
  def clashing_traits?
    return false unless @section == "traits"

    clashes = Trait.clashes(Trait.where(id: params.dig(:sim, :trait_ids)))
    return false if clashes.empty?

    @sim.errors.add(:base, Trait.clash_sentence(clashes))
    @chosen_trait_ids = Array(params.dig(:sim, :trait_ids)).compact_blank.map(&:to_i)
    render :edit, status: :unprocessable_content
    true
  end

  def set_sim
    @sim = Sim.where(game_save: Current.user.game_saves).find(params[:sim_id])
    @section = params[:id].presence_in(SECTIONS.keys) or raise ActionController::RoutingError, "No such section"
  end
end
