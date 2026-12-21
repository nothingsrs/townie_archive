class EmailConfirmationsMailer < ApplicationMailer
  def confirm(user)
    @user = user
    @link = email_confirmation_url(user.generate_token_for(:email_confirmation))

    mail subject: "Confirm your email for #{Site::NAME}", to: user.email_address
  end
end
