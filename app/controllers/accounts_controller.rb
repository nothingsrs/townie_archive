class AccountsController < ApplicationController
  include SidebarLayout

  # A separate copy of the player, so mistakes in the form don't show in the sidebar
  before_action -> { @user = User.find(Current.user.id) }

  def show
  end

  def update
    if @user.update(params.expect(user: %i[name say_autumn]))
      redirect_from_modal account_path, notice: "Changes saved."
    else
      render :show, status: :unprocessable_content
    end
  end

  def confirm_destroy
    redirect_to account_path unless turbo_frame_request?
  end

  def destroy
    unless params[:confirmation].to_s.strip == "DELETE"
      @problem = "Type DELETE in capital letters to confirm."
      return render :confirm_destroy, status: :unprocessable_content
    end

    @user.destroy!
    terminate_session
    redirect_from_modal new_session_path, notice: "Your account is deleted."
  end
end
