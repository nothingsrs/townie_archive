# Your inbox for player feedback: read it, give it a status and keep a private note
class FeedbackReviewsController < ApplicationController
  include SidebarLayout
  include AdminOnly

  def index
    @status = Feedback::STATUSES.key?(params[:status]) ? params[:status] : "open"
    @counts = Feedback.group(:status).count
    @feedbacks = Feedback.includes(:user).where(status: @status).order(created_at: :desc)
  end

  def update
    feedback = Feedback.find(params[:id])
    from = feedback.status

    if feedback.update(params.expect(feedback: %i[status note]))
      redirect_to feedback_reviews_path(status: from, anchor: ("feedback-#{feedback.id}" if feedback.status == from)),
                  notice: "Saved. #{"Moved to #{Feedback::STATUSES[feedback.status]}." unless feedback.status == from}".strip
    else
      redirect_to feedback_reviews_path(status: from), alert: feedback.errors.full_messages.to_sentence
    end
  end
end
