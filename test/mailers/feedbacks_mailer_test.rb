require "test_helper"

class FeedbacksMailerTest < ActionMailer::TestCase
  test "replying to the email writes to the player" do
    feedback = users(:one).feedbacks.create!(kind: "problem", message: "The lot picker is empty", page: "/households")
    email = FeedbacksMailer.received(feedback)

    assert_equal [ users(:one).email_address ], email.reply_to
    assert_match "a problem", email.subject
    assert_match "The lot picker is empty", email.body.to_s
    assert_match "/households", email.body.to_s
    assert_match "/stats/feedback#feedback-#{feedback.id}", email.body.to_s
  end

  test "it's only sent once there's an address to send it to" do
    assert_enqueued_emails(Site::EMAIL ? 1 : 0) { users(:one).feedbacks.create!(kind: "idea", message: "Add a family tree") }
  end
end
