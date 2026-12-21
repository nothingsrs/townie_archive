require "test_helper"

class EmailConfirmationsControllerTest < ActionDispatch::IntegrationTest
  PASSWORD = "silver-plumbob-1"

  setup { @user = users(:one) }

  test "signing up sends a link, and clicking it confirms the email" do
    perform_enqueued_jobs do
      post registration_url, params: { user: { name: "Naika33", email_address: "new@example.com", terms: "1",
                                               password: "password123", password_confirmation: "password123" } }
    end
    email = ActionMailer::Base.deliveries.sole
    assert_equal [ "new@example.com" ], email.to

    get root_url
    assert_select ".confirm-email", /new@example.com/

    get URI(email.text_part.body.to_s[%r{http\S+}]).path
    assert_redirected_to root_url
    assert_predicate User.find_by!(email_address: "new@example.com"), :email_confirmed?
    follow_redirect!
    assert_select ".confirm-email", 0
    assert_select ".form-notice", /confirmed/
  end

  test "the link works without being signed in, and more than once" do
    2.times do
      get email_confirmation_url(link_token)
      assert_redirected_to new_session_url
      assert_match "confirmed", flash[:notice]
    end
    assert_predicate @user.reload, :email_confirmed?
  end

  test "old and made-up links don't work" do
    old = link_token
    travel 4.days do
      get email_confirmation_url(old)
      assert_match "expired", flash[:alert]
    end
    get email_confirmation_url("made-up")
    assert_match "expired", flash[:alert]
    assert_not_predicate @user.reload, :email_confirmed?
  end

  test "a new email address has to be confirmed again, with a new link" do
    old = link_token
    @user.confirm_email
    @user.update!(password: PASSWORD)
    sign_in_as @user

    assert_enqueued_emails 1 do
      patch account_email_url, params: { user: { email_address: "new@example.com", password_challenge: PASSWORD } }
    end
    assert_not_predicate @user.reload, :email_confirmed?

    get email_confirmation_url(old)
    assert_not_predicate @user.reload, :email_confirmed?
    get email_confirmation_url(link_token)
    assert_predicate @user.reload, :email_confirmed?
  end

  test "sends another link, but only if it's needed" do
    post email_confirmations_url
    assert_redirected_to new_session_url

    sign_in_as @user
    assert_enqueued_emails(1) { post email_confirmations_url }
    @user.confirm_email
    assert_enqueued_emails(0) { post email_confirmations_url }
  end

  test "changing a name or password doesn't send anything" do
    assert_enqueued_emails(0) { @user.update!(name: "Naika33", password: PASSWORD) }
  end

  private

  def link_token = @user.reload.generate_token_for(:email_confirmation)
end
