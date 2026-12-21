class DismissedWarningsController < ApplicationController
  before_action -> { @warnings = DismissedWarning.where(user: Current.user) }

  def create
    @warnings.find_or_initialize_by(key: params[:key].to_s).update(situation: params[:situation].to_s)
    redirect_back_or_to root_path, notice: "Warning dismissed. You can bring it back in Settings.", status: :see_other
  end

  # Shows them all again
  def destroy
    @warnings.delete_all
    redirect_to account_path, notice: "Your dismissed warnings are back.", status: :see_other
  end
end
