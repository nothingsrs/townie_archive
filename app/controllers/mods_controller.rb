# The player's library of mods, CC and files. "Required" is about the open save only.
class ModsController < ApplicationController
  include SidebarLayout
  include Pagination

  FILTERS = %i[q kind category source used_by status importance].freeze

  before_action :set_mod, except: %i[index new create]
  before_action :set_record, only: %i[new create]

  def index
    @mods = Current.user.mods
    @filters = params.slice(*FILTERS).permit(*FILTERS)
    @required_ids = @mods.required_in(open_save).ids.to_set
    @results = paginate(@mods.matching(@filters, open_save).by_name)
               .includes(mod_attachments: %i[sim household save_lot])
  end

  def show
    @required = @mod.required_in?(open_save)
    @attachments = @mod.mod_attachments.in_save(open_save)
                       .includes(sim: :household, household: { save_lot: { lot: :world } }, save_lot: { lot: :world })
                       .sort_by { |attachment| attachment.record.name.downcase }
    @elsewhere = @mod.mod_attachments.count - @attachments.size
  end

  def new
    return redirect_to mods_path unless turbo_frame_request?

    @mod = Current.user.mods.new
  end

  def create
    @mod = Current.user.mods.new(mod_params)

    if save_mod
      redirect_from_modal @record ? polymorphic_path(@record) : mod_path(@mod), notice: "#{@mod.name} added."
    else
      render :new, status: :unprocessable_content
    end
  end

  # Just the name. Each card on the page has its own Change, in ModSectionsController.
  def edit
    redirect_to @mod unless turbo_frame_request?
  end

  # Also used by the switches on the entry's page, which send one change each
  def update
    @mod.assign_attributes(mod_params)

    if save_mod
      redirect_from_modal mod_path(@mod), notice: "Changes saved."
    else
      render :edit, status: :unprocessable_content
    end
  end

  def confirm_destroy
    redirect_to @mod unless turbo_frame_request?
  end

  def destroy
    @mod.destroy!
    redirect_from_modal mods_path, notice: "#{@mod.name} deleted."
  end

  private

  def open_save = Current.user.open_save

  def set_mod
    @mod = Current.user.mods.find(params[:id])
  end

  # Set when adding something new from a Sim's, household's or lot's page
  def set_record
    @record = ModAttachment.find_record(open_save, params[:attach_to]) if params[:attach_to].present?
  end

  def save_mod
    Mod.transaction do
      saved = @mod.save
      @mod.require_in(open_save, @mod.required_here) if saved && !@mod.required_here.nil?
      @mod.mod_attachments.create!(record: @record) if saved && @record
      saved
    end
  end

  def mod_params
    params.expect(mod: %i[name creator kind category url installed required_here notes])
  end
end
