# Chooses a dynasty's ideals or skills. The address says which, such as /dynasties/2/values/ideals/edit.
class DynastyValuesController < ApplicationController
  include DynastyPopups

  before_action :set_choices

  def edit
  end

  def update
    if @dynasty.update(@kind => Array.wrap(params[:choices]).map(&:to_s))
      redirect_from_modal dynasty_path(@dynasty), notice: "#{@kind.capitalize} saved."
    else
      render :edit, status: :unprocessable_content
    end
  end

  private

  def set_choices
    @kind = params[:id]
    @choices =
      case @kind
      when "ideals" then Dynasty::IDEALS
      when "skills" then Skill.order(:name).pluck(:name)
      else raise ActiveRecord::RecordNotFound
      end
  end
end
