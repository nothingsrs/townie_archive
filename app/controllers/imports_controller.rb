# Import from a spreadsheet: upload or paste, match the columns, then review. Each step is the same pop-up.
class ImportsController < ApplicationController
  include SidebarLayout

  before_action -> { redirect_to root_path unless turbo_frame_request? }, only: %i[new paste edit show]
  before_action :set_import, except: %i[new paste create]

  def new
  end

  def paste
  end

  def create
    start_import
    redirect_to edit_import_path, status: :see_other
  rescue SpreadsheetReader::Unreadable => error
    @problem = error.message
    render params.key?(:cells) ? :paste : :new, status: :unprocessable_content
  end

  # Step 2: which column is which
  def edit
  end

  def update
    changed = @import.match(params.fetch(:kinds, {}).to_unsafe_h, params.fetch(:columns, {}).to_unsafe_h, Array(params[:backup]))
    return redirect_to edit_import_path, status: :see_other if changed

    @problems = @import.column_problems
    return render :edit, status: :unprocessable_content if @problems.any?

    redirect_to import_path, status: :see_other
  end

  # Step 3: what will be added, and what to check first
  def show
    redirect_to edit_import_path if @import.column_problems.any?
  end

  def fix
    @import.fix(params[:key].to_s, params[:value].to_s.strip) if @import.plan.problems.any? { |problem| problem.key == params[:key] }
    redirect_to import_path, status: :see_other
  end

  def clear_fixes
    @import.update!(fixes: {})
    redirect_to import_path, status: :see_other
  end

  def finish
    plan = @import.plan
    return redirect_to(import_path, status: :see_other) if plan.empty? || @import.column_problems.any?

    Import.transaction do
      plan.save!
      @import.destroy!
      Current.user.update!(current_game_save: @import.game_save)
    end
    redirect_from_modal page_for(plan), notice: "#{helpers.import_summary(plan)} imported."
  rescue ActiveRecord::RecordInvalid => error
    @import = Import.find(@import.id)
    @problem = "Nothing was imported. #{error.message}"
    render :show, status: :unprocessable_content
  end

  private

  def page_for(plan)
    return sims_path if plan.additions["Sim"].positive?

    plan.additions["household"].positive? ? households_path : root_path
  end

  def start_import
    if params.key?(:cells)
      kind = params[:kind].presence_in(Import::KINDS.keys) || "sims"
      name = Import::KINDS[kind]
      Import.start(Current.user, "Pasted cells", { name => SpreadsheetReader.read_text(params[:cells].to_s) }, kind: kind)
    else
      file = params[:file]
      raise SpreadsheetReader::Unreadable, "Choose a file first." unless file.respond_to?(:original_filename)

      Import.start(Current.user, file.original_filename, SpreadsheetReader.read_file(file))
    end
  end

  def set_import
    @import = Import.find_by(user: Current.user)
    redirect_to new_import_path, status: :see_other unless @import
  end
end
