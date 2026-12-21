# See it at http://localhost:3000/rails/mailers/feedbacks_mailer/received
class FeedbacksMailerPreview < ActionMailer::Preview
  def received
    example = Feedback.new(user: User.first, kind: "problem", message: "The lot picker is empty.", page: "/households", created_at: Time.current)
    FeedbacksMailer.received(Feedback.last || example)
  end
end
