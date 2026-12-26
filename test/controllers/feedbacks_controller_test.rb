require "test_helper"

class FeedbacksControllerTest < ActionDispatch::IntegrationTest
  MODAL = { "Turbo-Frame" => "modal" }.freeze

  setup do
    @user = users(:one)
    sign_in_as @user
  end

  test "the sidebar and Help open the form, which says which page you're on" do
    [ root_url, help_url ].each do |address|
      get address
      assert_select "a[data-turbo-frame=modal][href='#{new_feedback_path}']", minimum: 1
      assert_select "turbo-frame#modal", 1
    end

    get new_feedback_url, headers: MODAL.merge("Referer" => sims_url(q: "pip"))
    assert_select "dialog input[type=radio]", 3
    assert_select "#feedback-hint", /you're on #{sims_path}, and may reply to #{@user.email_address}/
  end

  test "saves the message and goes back to the same page" do
    assert_difference "@user.feedbacks.count", 1 do
      post feedback_url, headers: { "Referer" => sims_url(q: "pip") }, params: { feedback: { kind: "idea", message: "Add a family tree" } }
    end
    assert_redirected_to sims_url(q: "pip")

    feedback = @user.feedbacks.last
    assert_predicate feedback, :kind_idea?
    assert_equal sims_path, feedback.page
    assert_match "Add a family tree", Feedback.latest.first
  end

  test "ignores other websites as the page" do
    post feedback_url, headers: { "Referer" => "https://elsewhere.test/sims" }, params: { feedback: { kind: "other", message: "Hello" } }
    assert_redirected_to root_url
    assert_nil @user.feedbacks.last.page
  end

  test "needs a message and a type we know" do
    [ { kind: "idea", message: " " }, { kind: "praise", message: "Hello" }, { kind: "idea", message: "a" * 5001 } ].each do |mistake|
      assert_no_difference("Feedback.count") { post feedback_url, headers: MODAL, params: { feedback: mistake } }
      assert_response :unprocessable_content
      assert_select "dialog .form-errors li", 1
    end
  end

  test "only signed-in players can send it, and it goes when their account does" do
    @user.feedbacks.create!(kind: "problem", message: "The lot picker is empty")
    @user.destroy!
    assert_equal 0, Feedback.count

    assert_no_difference("Feedback.count") { post feedback_url, params: { feedback: { kind: "idea", message: "Hello" } } }
    assert_redirected_to new_session_url
  end
end
