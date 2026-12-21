# One checklist of everything the open save needs.
class RequiredModsController < ApplicationController
  include SidebarLayout

  before_action -> { @game_save = Current.user.open_save }

  def edit
    return redirect_to mods_path unless turbo_frame_request?

    @mods = Current.user.mods.by_name
    @chosen = @mods.required_in(@game_save).ids
  end

  def update
    chosen = Current.user.mods.where(id: Array.wrap(params[:mod_ids]))

    ModRequirement.transaction do
      ModRequirement.where(game_save: @game_save).where.not(mod_id: chosen.select(:id)).delete_all
      chosen.each { |mod| mod.require_in(@game_save, true) }
    end

    redirect_from_modal mods_path, notice: "Requirements for #{@game_save.name} saved."
  end
end
