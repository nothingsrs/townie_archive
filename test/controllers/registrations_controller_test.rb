require "test_helper"

class RegistrationsControllerTest < ActionDispatch::IntegrationTest
  test "shows the sign-up page" do
    get new_registration_url
    assert_response :success
  end

  test "creates an account and signs in" do
    assert_difference "User.count", 1 do
      post registration_url, params: { user: valid_user }
    end
    assert_redirected_to root_url
    assert cookies[:session_id].present?
  end

  test "requires agreeing to the terms" do
    assert_no_difference "User.count" do
      post registration_url, params: { user: valid_user.merge(terms: "0") }
    end
    assert_response :unprocessable_content
  end

  test "requires matching passwords" do
    assert_no_difference "User.count" do
      post registration_url, params: { user: valid_user.merge(password_confirmation: "different1") }
    end
    assert_response :unprocessable_content
  end

  private

  def valid_user
    { name: "Naika33", email_address: "new@example.com",
      password: "password123", password_confirmation: "password123", terms: "1" }
  end
end
