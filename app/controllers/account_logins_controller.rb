# Unlinks Discord from Settings. Only an account with a password can, so nobody locks themselves out.
class AccountLoginsController < ApplicationController
  def destroy
    identity = Current.user.identities.find_by!(provider: params[:id])

    if Current.user.password_set?
      identity.destroy!
      redirect_to account_path, notice: "#{identity.provider_name} is unlinked. Sign in with your email and password."
    else
      redirect_to account_path, alert: "Set a password first, so you can still sign in."
    end
  end
end
