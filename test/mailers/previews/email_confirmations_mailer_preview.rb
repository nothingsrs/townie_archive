# Shows the email for the newest player who hasn't confirmed, and its link really works.
# See it at http://localhost:3000/rails/mailers/email_confirmations_mailer/confirm
class EmailConfirmationsMailerPreview < ActionMailer::Preview
  def confirm
    EmailConfirmationsMailer.confirm(User.where(email_confirmed_at: nil).order(:created_at).last || User.first)
  end
end
