# Units only exist as pop-ups on their rental's page.
class UnitsController < ApplicationController
  include SidebarLayout

  before_action :set_save_lot, only: %i[new create]
  before_action :set_unit, only: %i[edit update destroy]
  before_action :require_modal, only: %i[new edit]

  def new
    @unit = @save_lot.units.new(name: "Unit #{@save_lot.units.count + 1}")
  end

  def create
    @unit = @save_lot.units.new(unit_params)

    if @unit.save
      redirect_from_modal save_lot_path(@save_lot), notice: "#{@unit.name} added."
    else
      render :new, status: :unprocessable_content
    end
  end

  def edit
  end

  def update
    if @unit.update(unit_params)
      redirect_from_modal save_lot_path(@save_lot), notice: "Changes saved."
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    @unit.destroy!
    redirect_from_modal save_lot_path(@save_lot), notice: "#{@unit.name} removed."
  end

  private

  def save_lots
    SaveLot.where(game_save: Current.user.game_saves)
  end

  def set_save_lot
    @save_lot = save_lots.find(params[:save_lot_id])
  end

  def set_unit
    @unit = Unit.where(save_lot: save_lots).find(params[:id])
    @save_lot = @unit.save_lot
  end

  def require_modal
    redirect_to @save_lot unless turbo_frame_request?
  end

  def unit_params
    params.expect(unit: [ :name, :resident_id, :value, :rent_per_day, :lease_days, :rating, { rules: [] } ])
  end
end
