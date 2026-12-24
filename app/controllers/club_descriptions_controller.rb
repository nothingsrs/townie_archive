# Changes a club's description from its page
class ClubDescriptionsController < ApplicationController
  include ClubPopups

  def edit
  end

  def update
    @club.update!(params.expect(club: [ :description ]))
    redirect_from_modal club_path(@club), notice: @club.description.present? ? "Description saved." : "Description removed."
  end
end
