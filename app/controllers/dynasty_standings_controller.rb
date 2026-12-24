# Changes a dynasty's prestige and unity levels from its page
class DynastyStandingsController < ApplicationController
  include DynastyPopups

  def edit
  end

  def update
    if @dynasty.update(params.expect(dynasty: %i[prestige unity]))
      redirect_from_modal dynasty_path(@dynasty), notice: "#{@dynasty.name}'s standing is saved."
    else
      render :edit, status: :unprocessable_content
    end
  end
end
