# Pets only exist as pop-ups on their household's page.
class PetsController < ApplicationController
  include SidebarLayout

  before_action :set_household, only: %i[new create]
  before_action :set_pet, only: %i[edit update destroy]
  before_action :require_modal, only: %i[new edit]

  def new
    @pet = @household.pets.new
  end

  def create
    @pet = @household.pets.new(pet_params)

    if @pet.save
      redirect_from_modal household_path(@household), notice: "#{@pet.name} added."
    else
      render :new, status: :unprocessable_content
    end
  end

  def edit
  end

  def update
    if @pet.update(pet_params)
      redirect_from_modal household_path(@household), notice: "Changes saved."
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    @pet.destroy!
    redirect_from_modal household_path(@household), notice: "#{@pet.name} removed."
  end

  private

  def households
    Household.where(game_save: Current.user.game_saves)
  end

  def set_household
    @household = households.find(params[:household_id])
  end

  def set_pet
    @pet = Pet.where(household: households).find(params[:id])
    @household = @pet.household
  end

  def require_modal
    redirect_to @household unless turbo_frame_request?
  end

  def pet_params
    params.expect(pet: %i[name species breed])
  end
end
