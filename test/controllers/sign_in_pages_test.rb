require "test_helper"

class SignInPagesTest < ActionDispatch::IntegrationTest
  test "each page has its title, the banner and a way to the other one" do
    { new_session_url => [ "Welcome back", new_registration_path ],
      new_registration_url => [ "Create your account", new_session_path ],
      new_password_url => [ "Reset your password", new_session_path ] }.each do |address, (title, other)|
      get address
      assert_response :success
      assert_select "h1", title
      assert_select "a.site-banner", 1
      assert_select ".under-form a[href='#{other}']", 1
    end
  end

  test "a wrong password says so above the form" do
    post session_url, params: { email_address: "one@example.com", password: "wrong" }
    follow_redirect!
    assert_select ".auth-card .form-errors", "Try another email address or password."
  end
end
