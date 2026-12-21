# Checks that a player's email address is theirs, by sending it a link to click.
module EmailConfirmation
  extend ActiveSupport::Concern

  LINK_LASTS = 3.days

  included do
    # The link holds the address it was sent to, so it stops working if the player changes their email
    generates_token_for(:email_confirmation, expires_in: LINK_LASTS) { email_address }

    before_update -> { self.email_confirmed_at = nil }, if: :email_address_changed?

    # Signing up saves the player twice (the second time for their first save), so this notes that an email is due
    before_save -> { @confirmation_due = true }, if: :email_address_changed?
    after_commit :send_due_confirmation
    after_rollback -> { @confirmation_due = false }
  end

  def email_confirmed? = email_confirmed_at.present?

  def confirm_email
    update_columns(email_confirmed_at: Time.current) unless email_confirmed?
  end

  def send_email_confirmation
    EmailConfirmationsMailer.confirm(self).deliver_later unless email_confirmed?
  end

  private

  def send_due_confirmation
    return unless @confirmation_due

    @confirmation_due = false
    send_email_confirmation unless destroyed?
  end
end
