# Where Discord sends players back after they sign in there.
#   Signed in already:          links Discord to this account, from Settings.
#   Discord is linked:          signs in.
#   Verified email has account: links Discord to that account, then signs in.
#   Anyone else:                finishes signing up, which asks them to agree to the terms.
class OmniauthCallbacksController < ApplicationController
  allow_unauthenticated_access

  def create
    auth = request.env["omniauth.auth"] or return failure
    @provider, @uid = auth.provider.to_s, auth.uid.to_s
    @details = auth.dig("extra", "raw_info") || {}
    identity = Identity.find_by(provider: @provider, uid: @uid)

    if authenticated?
      connect(identity)
    elsif identity
      sign_in identity.user
    elsif !verified_email
      redirect_to new_session_path, alert: "Your #{provider_name} email isn't verified. Verify it in #{provider_name}, or sign up with your email instead."
    elsif (user = User.find_by(email_address: verified_email))
      user.identities.create!(provider: @provider, uid: @uid)
      user.confirm_email
      sign_in user, notice: "#{provider_name} is now linked to your account."
    else
      session[:signup] = { "provider" => @provider, "uid" => @uid, "email" => verified_email, "name" => display_name }
      redirect_to new_social_signup_path
    end
  end

  def failure
    redirect_to (authenticated? ? account_path : new_session_path), alert: "Signing in with Discord didn't finish. Try again, or use your email."
  end

  private

  def provider_name = Identity::PROVIDERS.fetch(@provider, @provider.to_s.titleize)

  def verified_email
    email = @details["email"].to_s.strip.downcase
    email if @details["verified"] && email.present?
  end

  def display_name
    (@details["global_name"].presence || @details["username"].presence || verified_email.split("@").first).to_s.squish.first(50)
  end

  def sign_in(user, notice: nil)
    start_new_session_for user
    redirect_to after_authentication_url, notice: notice
  end

  def connect(identity)
    user = Current.user
    if identity.nil?
      user.identities.create!(provider: @provider, uid: @uid)
      redirect_to account_path, notice: "#{provider_name} is now linked. You can use it to sign in."
    elsif identity.user_id == user.id
      redirect_to account_path, notice: "#{provider_name} was already linked."
    else
      redirect_to account_path, alert: "That #{provider_name} account is linked to a different #{Site::NAME} account."
    end
  rescue ActiveRecord::RecordInvalid
    redirect_to account_path, alert: "Your account already has a #{provider_name} login. Unlink it first."
  end
end
