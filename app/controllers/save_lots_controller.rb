class SaveLotsController < ApplicationController
  include SidebarLayout

  before_action :set_save_lot
  before_action :require_editable, only: %i[edit owner confirm_reset reset]
  before_action :require_modal, only: %i[edit owner confirm_reset]

  def show
  end

  def edit
  end

  def owner
  end

  # Used by the Edit, Owner and Move out pop-ups, and the build status menu in the lot list.
  def update
    @save_lot.assign_attributes(save_lot_params)

    if turbo_frame_request?
      if save_with_moves
        redirect_from_modal save_lot_path(@save_lot), notice: "Changes saved."
      else
        popup = only_moves_needed? ? :move_out : :edit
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
