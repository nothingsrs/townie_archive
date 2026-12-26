class SaveLotsController < ApplicationController
  include SidebarLayout

  before_action :set_save_lot
  before_action :require_editable, only: %i[edit basics owner value notes occupant move_in confirm_reset reset]
  before_action -> { redirect_to @save_lot if @save_lot.fixed_type? }, only: :basics
  before_action :require_modal, only: %i[edit basics owner value notes occupant confirm_reset]

  # The pop-ups that change one card on the lot's page, shown again if what's typed can't be saved
  CARD_POPUPS = %w[basics owner value notes].freeze

  def show
  end

  def edit
  end

  def basics
  end

  def owner
  end

  def value
  end

  def notes
  end

  # Choose who lives on an ordinary home lot: a household without a home, or one moving from elsewhere
  def occupant
    @current = @save_lot.household
    households = @save_lot.game_save.households.where.not(id: @current&.id).by_name.includes(:sims, :pets, :save_lot, :unit)
    @homeless, @elsewhere = households.partition { |household| household.home_choice.nil? }
  end

  def move_in
    current = @save_lot.household

    if params[:move_out].present?
      current&.update!(home_choice: nil)
      return redirect_from_modal(save_lot_path(@save_lot), notice: current ? "#{current.name} moved out of #{@save_lot.name}." : "Nobody lives here.")
    end

    household = @save_lot.game_save.households.find_by(id: params[:household_id])
    return redirect_from_modal(save_lot_path(@save_lot), notice: "No household was chosen.") unless household

    Household.transaction do
      current.update!(home_choice: nil) if current && current != household
      household.update!(home_choice: "lot-#{@save_lot.id}")
    end
    redirect_from_modal save_lot_path(@save_lot), notice: "#{household.name} now lives at #{@save_lot.name}."
  rescue ActiveRecord::RecordInvalid => error
    redirect_from_modal save_lot_path(@save_lot), notice: error.record.errors.full_messages.to_sentence
  end

  # Used by the Edit, Move out and card pop-ups, the world page's build status menus, and the lot page's build status.
  def update
    @save_lot.assign_attributes(save_lot_params)

    if turbo_frame_request?
      if save_with_moves
        redirect_from_modal return_path, notice: "Changes saved."
      else
        popup = only_moves_needed? ? :move_out : (params[:popup].presence_in(CARD_POPUPS) || :edit)
        render popup, status: :unprocessable_content
      end
    elsif @save_lot.save
      respond_to do |format|
        format.html { redirect_to @world }
        format.turbo_stream
      end
    else
      redirect_to @world, alert: @save_lot.errors.full_messages.to_sentence
    end
  end

  def confirm_reset
    @save_lot.assign_defaults
    @moving = @save_lot.households_to_move_out
  end

  def reset
    @save_lot.assign_defaults

    if save_with_moves
      @save_lot.units.vacant.destroy_all
      @save_lot.photo&.destroy!
      redirect_from_modal save_lot_path(@save_lot), notice: "#{@save_lot.name} is back to its default."
    else
      render :confirm_reset, status: :unprocessable_content
    end
  end

  private

  def set_save_lot
    @save_lot = SaveLot.where(game_save: Current.user.game_saves).find(params[:id])
    @world = @save_lot.world
  end

  def require_editable
    redirect_to @save_lot, alert: "#{@save_lot.name} can't be edited." unless @save_lot.editable?
  end

  # Edit and Reset only exist as pop-ups, so typing their address opens the lot instead.
  def require_modal
    redirect_to @save_lot unless turbo_frame_request?
  end

  # The lot value can also be changed from the page of a household that lives here
  def return_path
    household = @save_lot.households.find_by(id: params[:household_id])
    household ? household_path(household) : save_lot_path(@save_lot)
  end

  # If the new lot type leaves anyone without a home, this saves nothing
  # until the player has chosen where they go.
  def save_with_moves
    new_homes = params.slice(:homes).permit(homes: {})[:homes]
    @moving = @save_lot.households_to_move_out

    if @moving.any? && new_homes.nil?
      @save_lot.validate
      false
    else
      @save_lot.save_and_move_out(@moving, new_homes)
    end
  end

  def only_moves_needed?
    @moving.any? && @save_lot.errors.all? { |error| error.type == :occupied }
  end

  def save_lot_params
    params.expect(save_lot: %i[name lot_type_id build_status value notes owner_id])
  end
end
