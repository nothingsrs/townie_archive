# Attaches entries from the library to one Sim, household or lot, from that record's page.
class RecordModsController < ApplicationController
  include SidebarLayout

  before_action -> { @record = ModAttachment.find_record(Current.user.open_save, params[:record]) }

  def new
    return redirect_to @record unless turbo_frame_request?

    @mods = available_mods.by_name
  end

  def create
    mods = available_mods.where(id: Array.wrap(params[:mod_ids])).to_a
    ModAttachment.transaction { mods.each { |mod| mod.mod_attachments.create!(record: @record) } }

    notice = mods.any? ? "#{mods.map(&:name).to_sentence} attached." : "Nothing was chosen."
    redirect_from_modal polymorphic_path(@record), notice: notice
  end

  private

  def available_mods
    Current.user.mods.where.not(id: ModAttachment.of(@record).select(:mod_id))
  end
end
