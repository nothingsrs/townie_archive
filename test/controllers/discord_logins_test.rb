require "test_helper"

class DiscordLoginsTest < ActionDispatch::IntegrationTest
  setup do
    OmniAuth.config.test_mode = true
    discord_says(uid: "4242", email: "pixel@example.com", verified: true, name: "Pixel")
  end

  teardown do
    OmniAuth.config.mock_auth[:discord] = nil
    OmniAuth.config.test_mode = false
  end

  test "the sign-in and sign-up pages have the button" do
    [ new_session_path, new_registration_path ].each do |page|
      get page
      assert_select "form.social-login[action='/auth/discord'][method=post] button", /Continue with Discord/
    end
  end

  test "a new player finishes signing up by agreeing to the terms, and their email is confirmed" do
    get "/auth/discord/callback"
    assert_redirected_to new_social_signup_path
    follow_redirect!
    assert_select "input[name='user[name]'][value='Pixel']"

    assert_no_difference("User.count") { post social_signup_path, params: { user: { name: "Pixel", terms: "0" } } }
    assert_response :unprocessable_content

    assert_difference("User.count", 1) { post social_signup_path, params: { user: { name: "Pixel", terms: "1" } } }
    user = User.find_by!(email_address: "pixel@example.com")
    assert user.email_confirmed?
    assert_not user.password_set?
    assert_equal "4242", user.login_for("discord").uid
    assert_redirected_to root_path
  end

  test "coming back signs in, and a verified email links Discord to an existing account" do
    user = users(:one)
    discord_says(uid: "777", email: user.email_address, verified: true)

    get "/auth/discord/callback"
    assert_equal user, Identity.find_by!(uid: "777").user
    follow_redirect!
    assert_response :success

    delete session_path
    assert_no_difference("Identity.count") { get "/auth/discord/callback" }
    assert_redirected_to root_url
  end

  test "an unverified Discord email can't sign up or take over an account" do
    discord_says(uid: "999", email: users(:one).email_address, verified: false)

    get "/auth/discord/callback"
    assert_redirected_to new_session_path
    assert_nil Identity.find_by(uid: "999")
  end

  test "linking and unlinking from Settings, never leaving an account without a way in" do
    user = users(:one)
    sign_in_as user

    get "/auth/discord/callback"
    assert_redirected_to account_path
    assert user.reload.login_for("discord")

    delete account_login_path("discord")
    assert_nil user.reload.login_for("discord")

    user.update_columns(password_set: false)
    user.identities.create!(provider: "discord", uid: "4242-again")
    delete account_login_path("discord")
    assert user.reload.login_for("discord"), "an account without a password keeps its only way in"
  end

  test "an account made with Discord can set a password without a current one" do
    get "/auth/discord/callback"
    post social_signup_path, params: { user: { name: "Pixel", terms: "1" } }
    user = User.find_by!(email_address: "pixel@example.com")

    get account_path
    assert_select "a", "Set a password"

    patch account_password_path, params: { user: { password: "brand-new-pass", password_confirmation: "brand-new-pass" } }
    assert user.reload.password_set?
    assert user.authenticate("brand-new-pass")
  end

  test "a cancelled login goes back to sign in" do
    get "/auth/failure", params: { message: "access_denied" }
    assert_redirected_to new_session_path
  end

  private

  def discord_says(uid:, email:, verified:, name: "Pixel")
    OmniAuth.config.mock_auth[:discord] = OmniAuth::AuthHash.new(
      provider: "discord", uid: uid, info: { name: name, email: email },
      extra: { raw_info: { "id" => uid, "username" => name.downcase, "global_name" => name, "email" => email, "verified" => verified } }
    )
  end
end
