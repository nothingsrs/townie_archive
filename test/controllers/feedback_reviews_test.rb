require "test_helper"

class FeedbackReviewsTest < ActionDispatch::IntegrationTest
  setup do
    @admin = users(:one)
    @admin.update!(admin: true)
    @feedback = @admin.feedbacks.create!(kind: "idea", message: "Add a family tree", page: "/sims")
  end

  test "players can't see it" do
    @admin.update!(admin: false)
    sign_in_as @admin
    get feedback_reviews_url
    assert_response :not_found
    patch feedback_review_url(@feedback), params: { feedback: { status: "done" } }
    assert_response :not_found
    assert_predicate @feedback.reload, :status_open?
  end

  test "new feedback starts open, and shows in the Open tab" do
    sign_in_as @admin
    get feedback_reviews_url
    assert_response :success
    assert_select "#feedback-#{@feedback.id} .feedback-message", "Add a family tree"
    assert_select ".feedback-tabs a", 4
    assert_select ".feedback-tabs a[aria-current=page]", /Open \(1\)/
  end

  test "moving it to another status takes it off the tab" do
    sign_in_as @admin
    patch feedback_review_url(@feedback), params: { feedback: { status: "planned", note: "After story progression" } }
    assert_redirected_to feedback_reviews_path(status: "open")
    assert_predicate @feedback.reload, :status_planned?
    assert_equal "After story progression", @feedback.note

    get feedback_reviews_url(status: "planned")
    assert_select "#feedback-#{@feedback.id}", 1
    get feedback_reviews_url
    assert_select "#feedback-#{@feedback.id}", 0
  end

  test "Stats links to the open feedback" do
    sign_in_as @admin
    get stats_url
    assert_select ".stats-feedback-link a[href='#{feedback_reviews_path}']", /1 open message/
  end
end
