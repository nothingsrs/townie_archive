# Attaches an entry to Sims, households and lots, from the entry's page. Also detaches it, from either side.
class ModAttachmentsController < ApplicationController
  include SidebarLayout

  before_action :set_mod
  before_action :set_kind, only: %i[new create]

  def new
    return redirect_to @mod unless turbo_frame_request?

    @records = available_records
  end

  def create
    records = available_records.where(id: Array.wrap(params[:record_ids])).to_a
    ModAttachment.transaction { records.each { |record| @mod.mod_attachments.create!(record: record) } }

    notice = records.any? ? "Attached to #{records.map(&:name).to_sentence}." : "Nothing was chosen."
    redirect_from_modal mod_path(@mod), notice: notice
  end

  def destroy
    attachment = @mod.mod_attachments.find(params[:id])
    record = attachment.record
    attachment.destroy!

    redirect_to params[:from] == "record" ? record : @mod, notice: "#{@mod.name} detached from #{record.name}.", status: :see_other
  end

  private

  def set_mod
    @mod = Current.user.mods.find(params[:mod_id])
  end

  def set_kind
    @kind = ModAttachment::KINDS.key?(params[:kind]) ? params[:kind] : "sim"
  end

  # Everything of this kind in the open save that doesn't have the entry yet
  def available_records
    column = ModAttachment::COLUMNS[@kind]
    attached = @mod.mod_attachments.where.not(column => nil).select(column)
    records = ModAttachment.records(Current.user.open_save, @kind).where.not(id: attached)

    case @kind
    when "sim" then records.by_name.includes(:household)
    when "household" then records.by_name.includes(save_lot: { lot: :world })
    else records.order(:name, :id).includes(lot: :world)
    end
  end
end
