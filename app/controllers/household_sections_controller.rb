# Changes one card of a household's page from its own pop-up: the basics, funds, home or notes.
class HouseholdSectionsController < ApplicationController
  include SidebarLayout

  SECTIONS = { "basics" => %i[generation ea_family roommates], "finances" => %i[funds], "home" => %i[home_choice], "notes" => %i[notes] }.freeze
  TITLES = { "basics" => "Change the basics", "finances" => "Change funds", "home" => "Change home", "notes" => "Change notes" }.freeze
  NOTICES = { "basics" => "Changes saved.", "finances" => "Funds saved.", "home" => "Home saved.", "notes" => "Notes saved." }.freeze

  before_action :set_household
  before_action -> { redirect_to @household unless turbo_frame_request? }, only: :edit

  def edit
  end

  def update
    if @household.update(params.expect(household: SECTIONS[@section]))
      redirect_from_modal household_path(@household), notice: NOTICES[@section]
    else
      render :edit, status: :unprocessable_content
    end
  end

  private

  def set_household
    @household = Household.where(game_save: Current.user.game_saves).find(params[:household_id])
    @section = params[:id].presence_in(SECTIONS.keys) or raise ActionController::RoutingError, "No such section"
  end
end
