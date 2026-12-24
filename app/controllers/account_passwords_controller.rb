# Changes the password while signed in. PasswordsController is for people who forgot theirs.
class AccountPasswordsController < ApplicationController
  include SidebarLayout

  rate_limit to: 10, within: 3.minutes, only: :update,
             with: -> { redirect_from_modal account_path, notice: "Too many tries. Wait a few minutes, then try again." }

  before_action -> { @user = User.find(Current.user.id) }

  def edit
    redirect_to account_path unless turbo_frame_request?
  end

  def update
    # An account made with Discord has no password to check yet
    fields = @user.password_set? ? %i[password password_confirmation password_challenge] : %i[password password_confirmation]
    defaults = @user.password_set? ? { password_confirmation: "", password_challenge: "" } : { password_confirmation: "" }
    @user.assign_attributes(params.expect(user: fields).with_defaults(defaults))
    first_password = !@user.password_set?

    if new_password? && @user.save
      @user.sessions.where.not(id: Current.session.id).destroy_all
      redirect_from_modal account_path, notice: first_password ? "Password set. You can sign in with your email too." : "Password changed. Your other devices are signed out."
    else
      render :edit, status: :unprocessable_content
    end
  end

  private

  # Rails ignores an empty password instead of refusing it
  def new_password?
    return true if params.dig(:user, :password).present?

    @user.errors.add(:password, :blank)
    false
  end
end
