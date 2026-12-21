# Adds several links at once: paste them, check what we made of them, then save.
class ModBatchesController < ApplicationController
  include SidebarLayout

  MAX_LINKS = 50

  before_action :set_options

  def new
    redirect_to mods_path unless turbo_frame_request?
  end

  def review
    lines = params[:links].to_s.lines.map(&:strip).compact_blank.uniq
    entries = lines.first(MAX_LINKS).map { |line| entry_from(line) }.uniq(&:url)

    in_library = Current.user.mods.where(url: entries.map(&:url)).pluck(:url)
    @repeats, entries = entries.partition { |mod| in_library.include?(mod.url) }
    @mods, @unreadable = entries.partition { |mod| link_ok?(mod) }
    @left_out = [ lines.size - MAX_LINKS, 0 ].max

    return unless @mods.empty?

    @problem = lines.empty? ? "Paste at least one link." : "There's nothing new to add. Those links are already in your library, or they aren't web addresses."
    render :new, status: :unprocessable_content
  end

  def create
    @mods = params.expect(mods: [ %i[name kind category url] ]).first(MAX_LINKS).map { |entry| Current.user.mods.new(entry.merge(installed: @installed)) }
    return render :review, status: :unprocessable_content unless @mods.map(&:valid?).all?

    Mod.transaction { @mods.each { |mod| save_entry(mod) } }
    redirect_from_modal @record ? polymorphic_path(@record) : mods_path, notice: "#{helpers.pluralize(@mods.size, "entry")} added."
  end

  private

  # These apply to every link, and are carried from the first step to the last
  def set_options
    @game_save = Current.user.open_save
    @record = ModAttachment.find_record(@game_save, params[:attach_to]) if params[:attach_to].present?
    @installed = params[:installed] == "1"
    @required = params[:required] == "1"
  end

  def entry_from(line)
    Current.user.mods.new(url: line, category: "Other").tap do |mod|
      guess = LinkGuess.new(mod.url)
      mod.assign_attributes(name: guess.name, kind: guess.kind)
    end
  end

  # Also fills in the source. Names can still be missing at this point.
  def link_ok?(mod)
    mod.validate
    ok = (mod.errors.attribute_names - [ :name ]).empty?
    mod.errors.clear
    ok
  end

  def save_entry(mod)
    mod.save!
    mod.require_in(@game_save, true) if @required
    mod.mod_attachments.create!(record: @record) if @record
  end
end
