# Small businesses only exist as pop-ups, opened from their owner's page or their lot's page.
class SmallBusinessesController < ApplicationController
  include SidebarLayout

  before_action :set_business, only: %i[edit update destroy]
  before_action :require_modal, only: %i[new edit]

  def new
    @business = Current.user.open_save.small_businesses.new(
      owner_id: params[:owner], save_lot_id: params[:lot], location: params[:lot] ? "separate" : "home"
    )
  end

  def create
    @business = Current.user.open_save.small_businesses.new(business_params)

    if @business.save
      redirect_from_modal return_path, notice: saved_notice("#{@business.name} added.")
    else
      render :new, status: :unprocessable_content
    end
  end

  def edit
  end

  def update
    if @business.update(business_params)
      redirect_from_modal return_path, notice: saved_notice("Changes saved.")
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    path = return_path
    @business.destroy!
    redirect_from_modal path, notice: "#{@business.name} deleted."
  end

  private

  def set_business
    @business = SmallBusiness.where(game_save: Current.user.game_saves).find(params[:id])
  end

  # Back to the lot if that's where the pop-up was opened, otherwise to the owner
  def return_path
    params[:from] == "lot" && @business.save_lot ? save_lot_path(@business.save_lot) : sim_path(@business.owner)
  end

  # Also says when the owner's home lot changed type
  def saved_notice(message)
    home = @business.relabelled_home
    home ? "#{message} #{home.name} is now a #{home.lot_type.name} lot." : message
  end

  def require_modal
    redirect_to(@business ? @business.owner : sims_path) unless turbo_frame_request?
  end

  def business_params
    params.expect(small_business: %i[name kind owner_id location save_lot_id])
  end
end
