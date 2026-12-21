class ClubActivitiesController < ApplicationController
  include ClubPopups

  def edit
    @activities_by_category = Activity.order(:category, :name).group_by(&:category)
  end

  def update
    @club.activities = Activity.where(id: Array.wrap(params[:activity_ids])).to_a
    redirect_from_modal club_path(@club), notice: "Activities saved."
  end
end
