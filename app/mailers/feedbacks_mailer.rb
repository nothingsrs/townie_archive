# Sends a player's feedback to you. Replying to the email writes back to the player.
class FeedbacksMailer < ApplicationMailer
  def received(feedback)
    mail to: Site::EMAIL, reply_to: feedback.user.email_address,
         subject: "#{Site::NAME} feedback: #{Feedback::KINDS[feedback.kind].downcase}",
         body: "#{feedback.summary}Open it: #{feedback_reviews_url(anchor: "feedback-#{feedback.id}")}\n", content_type: "text/plain"
  end
end
