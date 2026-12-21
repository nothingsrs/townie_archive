class ClubHangoutsController < ApplicationController
  include ClubPopups

  def edit
  end

  def update
    if @club.update(params.expect(club: [ :hangout_choice ]))
      redirect_from_modal club_path(@club), notice: notice_text
    else
      render :edit, status: :unprocessable_content
    end
  end

  private

  def notice_text
    place = @club.hangout_lot&.name || (@club.hangout_lot_type && helpers.any_lot(@club.hangout_lot_type).downcase)
    place ? "#{@club.name} now meets at #{place}." : "#{@club.name} has no hangout now."
  end
end
