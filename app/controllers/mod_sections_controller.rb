# Changes one card of a mod's, CC's or file's page from its own pop-up: the basics, link or notes.
class ModSectionsController < ApplicationController
  include SidebarLayout

  SECTIONS = { "basics" => %i[creator kind category], "link" => %i[url], "notes" => %i[notes] }.freeze
  TITLES = { "basics" => "Change the basics", "link" => "Change link", "notes" => "Change notes" }.freeze
  NOTICES = { "basics" => "Changes saved.", "link" => "Link saved.", "notes" => "Notes saved." }.freeze

  before_action :set_mod
  before_action -> { redirect_to @mod unless turbo_frame_request? }, only: :edit

  def edit
  end

  def update
    if @mod.update(params.expect(mod: SECTIONS[@section]))
      redirect_from_modal mod_path(@mod), notice: NOTICES[@section]
    else
      render :edit, status: :unprocessable_content
    end
  end

  private

  def set_mod
    @mod = Current.user.mods.find(params[:mod_id])
    @section = params[:id].presence_in(SECTIONS.keys) or raise ActionController::RoutingError, "No such section"
  end
end
