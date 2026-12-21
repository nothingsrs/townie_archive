class HouseholdsController < ApplicationController
  include SidebarLayout
  include Pagination

  FILTERS = %i[q world type generation ea_family home].freeze

  before_action :set_household, except: %i[index new create]

  def index
    @households = Current.user.open_save.households
    @filters = params.slice(*FILTERS).permit(*FILTERS)
    @results = paginate(@households.matching(@filters).by_name)
               .includes(:sims, :pets, :unit, save_lot: { lot: :world })
  end

  def show
  end

  def new
    return redirect_to households_path unless turbo_frame_request?

    @household = Current.user.open_save.households.new(home_choice: params[:lot] && "lot-#{params[:lot]}")
  end

  def create
    @household = Current.user.open_save.households.new(household_params)

    if @household.save
      redirect_from_modal household_path(@household), notice: "#{@household.name} added."
    else
      render :new, status: :unprocessable_content
    end
  end

  def edit
    redirect_to @household unless turbo_frame_request?
  end

  def update
    if @household.update(household_params)
      redirect_from_modal household_path(@household), notice: "Changes saved."
    else
      render :edit, status: :unprocessable_content
    end
  end

  def confirm_destroy
    redirect_to @household unless turbo_frame_request?
  end

  def destroy
    @household.destroy!
    redirect_from_modal households_path, notice: "#{@household.name} deleted."
  end

  private

  def set_household
    @household = Household.where(game_save: Current.user.game_saves).find(params[:id])
  end

  def household_params
    params.expect(household: %i[name home_choice funds generation ea_family roommates gallery_url notes])
  end
end
