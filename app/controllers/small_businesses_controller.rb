# Small businesses only exist as pop-ups, opened from their owner's page or their lot's page.
class SmallBusinessesController < ApplicationController
  include SidebarLayout

  before_action :set_business, only: %i[edit update destroy]
  before_action :set_place, only: %i[new create edit update]
  before_action :require_modal, only: %i[new edit]

  def new
    @business = Current.user.open_save.small_businesses.new(owner_id: params[:owner], location: "home", **place_details)
  end

  def create
    @business = Current.user.open_save.small_businesses.new(business_details)

    if @business.save
      redirect_from_modal return_path, notice: saved_notice("#{@business.name} added.")
    else
      render :new, status: :unprocessable_content
    end
  end

  def edit
  end

  def update
    if @business.update(business_details)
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

  # From a lot's page, the business is at that lot, so the pop-up doesn't ask where.
  # A home's businesses belong to the Sims who live there. Anyone can run a venue.
  def set_place
    game_save = @business ? @business.game_save : Current.user.open_save
    @place = @business ? @business.lot : game_save.save_lots.find_by(id: params[:lot]) if params[:from] == "lot"
    @owners = (@place && !@place.lot_type&.venue? ? Sim.where(household: @place.households) : game_save.sims).by_name
  end

  def place_details
    return {} unless @place

    @place.lot_type&.venue? ? { location: "separate", save_lot_id: @place.id } : { location: "home", save_lot_id: nil }
  end

  # A Sim who isn't in the list is left out, so the form asks for an owner
  def business_details
    return business_params unless @place

    business_params.merge(owner_id: @owners.find_by(id: business_params[:owner_id])&.id, **place_details)
  end

  # Back to the lot if that's where the pop-up was opened, otherwise to the owner
  def return_path
    params[:from] == "lot" && @business.lot ? save_lot_path(@business.lot) : sim_path(@business.owner)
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
