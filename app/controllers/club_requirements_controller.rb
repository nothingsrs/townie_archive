class ClubRequirementsController < ApplicationController
  include ClubPopups

  def new
  end

  # Saves everything that was ticked, or nothing if any of it is wrong.
  def create
    requirements = Array.wrap(params[:choices]).map do |choice|
      ClubRequirement.new(club: @club, choice: choice, level: params[:level])
    end

    @error = "Tick at least one value" if requirements.empty?
    @error ||= requirements.find(&:invalid?)&.errors&.full_messages&.first

    if @error
      render :new, status: :unprocessable_content
    else
      ClubRequirement.transaction { requirements.each(&:save!) }
      redirect_from_modal club_path(@club), notice: "#{"Requirement".pluralize(requirements.size)} added."
    end
  end

  def destroy
    @club.requirements.find(params[:id]).destroy!
    redirect_to @club, notice: "Requirement removed.", status: :see_other
  end
end
