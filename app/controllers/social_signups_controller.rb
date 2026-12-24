# The last step of signing up with Discord: a display name, and agreeing to the terms.
class SocialSignupsController < ApplicationController
  allow_unauthenticated_access
  rate_limit to: 10, within: 3.minutes, only: :create, with: -> { redirect_to new_session_path, alert: "Try again later." }

  before_action :set_signup

  def new
    @user = User.new(name: @signup["name"], email_address: @signup["email"])
  end

  def create
    @user = User.new_from_login(provider: @signup["provider"], uid: @signup["uid"], email_address: @signup["email"],
                                name: params.dig(:user, :name), terms: params.dig(:user, :terms))

    if @user.save
      session.delete(:signup)
      start_new_session_for @user
      redirect_to root_path, notice: "Welcome to #{Site::NAME}!"
    else
      render :new, status: :unprocessable_content
    end
  end

  private

  def set_signup
    @signup = session[:signup]
    redirect_to new_registration_path, alert: "Start again with Continue with Discord." unless @signup
  end

  def provider_name = Identity::PROVIDERS[@signup["provider"]]
  helper_method :provider_name
end
