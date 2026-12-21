class EmailConfirmationsController < ApplicationController
  # The link works on any device, whether or not the player is signed in there
  allow_unauthenticated_access only: :show

  rate_limit to: 3, within: 10.minutes, only: :create, by: -> { Current.user.id },
             with: -> { redirect_back_or_to root_path, alert: "You've asked for a few links already. Wait 10 minutes, then try again." }

  # Where the link in the email goes
  def show
    user = User.find_by_token_for(:email_confirmation, params[:token])
    destination = authenticated? ? root_path : new_session_path

    if user
      user.confirm_email
      redirect_to destination, notice: "Your email is confirmed. Thank you!"
    else
      redirect_to destination, alert: "That link has expired, or it was for an old email address. You can send a new one once you're signed in."
    end
  end

  # Sends another link
  def create
    Current.user.send_email_confirmation
    redirect_back_or_to root_path, status: :see_other,
                        notice: "We sent a new link to #{Current.user.email_address}. If you can't see it, check your spam folder."
  end
end
