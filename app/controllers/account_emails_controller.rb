# Changing the email needs the current password, because the email is how you get back into an account.
# An account made with Discord signs in with Discord, so it has no password to ask for.
class AccountEmailsController < ApplicationController
  include SidebarLayout

  rate_limit to: 10, within: 3.minutes, only: :update,
             with: -> { redirect_from_modal account_path, notice: "Too many tries. Wait a few minutes, then try again." }

  before_action -> { @user = User.find(Current.user.id) }

  def edit
    redirect_to account_path unless turbo_frame_request?
  end

  def update
    # An empty challenge is still checked. A missing one wouldn't be. An account made with Discord has no password yet.
    changes = @user.password_set? ? params.expect(user: %i[email_address password_challenge]).with_defaults(password_challenge: "") : params.expect(user: %i[email_address])
    if @user.update(changes)
      redirect_from_modal account_path, notice: email_notice
    else
      render :edit, status: :unprocessable_content
    end
  end

  private

  def email_notice
    return "Your email is now #{@user.email_address}." unless @user.saved_change_to_email_address?

    "Your email is now #{@user.email_address}. We sent it a link to confirm it's yours."
  end
end
