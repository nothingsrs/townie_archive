require "test_helper"

class AccountsControllerTest < ActionDispatch::IntegrationTest
  MODAL = { "Turbo-Frame" => "modal" }.freeze
  PASSWORD = "silver-plumbob-1"

  setup do
    @user = users(:one)
    @user.update!(password: PASSWORD)
    sign_in_as @user
  end

  test "shows the account, and each pop-up opens" do
    get account_url
    assert_response :success
    assert_select "input[name='user[name]'][value=?]", @user.name
    assert_select ".save-rows strong", "Oakmere Legacy"
    assert_select ".save-rows a[href='#{edit_game_save_path(game_saves(:one))}']", "Edit"
    assert_select ".save-rows .chip", "Current"

    [ edit_account_email_url, edit_account_password_url, confirm_destroy_account_url ].each do |address|
      get address, headers: MODAL
      assert_select "dialog form", 1
    end
  end

  test "changes the name, and keeps it when it's blank" do
    patch account_url, params: { user: { name: "Naika33" } }
    assert_equal "Naika33", @user.reload.name

    patch account_url, params: { user: { name: " " } }
    assert_response :unprocessable_content
    assert_select ".form-errors li", 1
    assert_equal "Naika33", @user.reload.name
  end

  test "says Autumn everywhere once it's chosen" do
    game_saves(:one).update!(starting_season: "fall")
    get account_url
    assert_select ".row-list small", /Started in Fall/

    patch account_url, params: { user: { say_autumn: "1" } }
    get account_url
    assert_select ".row-list small", /Started in Autumn/
    assert_select ".save-card-season", "Started in Autumn"
  end

  test "this form can't change the email or password" do
    patch account_url, params: { user: { name: "Naika33", email_address: "new@example.com", password: "another-one-1" } }
    @user.reload
    assert_not_equal "new@example.com", @user.email_address
    assert @user.authenticate(PASSWORD)
  end

  test "changes the email with the current password" do
    patch account_email_url, params: { user: { email_address: " New@Example.com ", password_challenge: PASSWORD } }
    assert_redirected_to account_url
    assert_equal "new@example.com", @user.reload.email_address
  end

  test "won't change the email without the right password, or to one that's taken" do
    [ { email_address: "new@example.com", password_challenge: "wrong" }, { email_address: "new@example.com" },
      { email_address: users(:two).email_address, password_challenge: PASSWORD }, { email_address: "nope", password_challenge: PASSWORD } ].each do |details|
      assert_no_changes -> { @user.reload.email_address } do
        patch account_email_url, headers: MODAL, params: { user: details }
      end
      assert_response :unprocessable_content
      assert_select "dialog .form-errors li", 1
    end
  end

  test "changes the password and signs out other devices" do
    other_device = @user.sessions.create!
    patch account_password_url, params: { user: { password_challenge: PASSWORD, password: "golden-plumbob-2", password_confirmation: "golden-plumbob-2" } }
    assert_redirected_to account_url

    assert @user.reload.authenticate("golden-plumbob-2")
    assert_not Session.exists?(other_device.id)
    get account_url
    assert_response :success
    assert_select "p", /Last changed less than a minute ago/
  end

  test "won't change the password when something is wrong" do
    good = { password_challenge: PASSWORD, password: "golden-plumbob-2", password_confirmation: "golden-plumbob-2" }
    [ { password_challenge: "wrong" }, { password: "", password_confirmation: "" }, { password: "short", password_confirmation: "short" },
      { password_confirmation: "different" } ].each do |mistake|
      patch account_password_url, headers: MODAL, params: { user: good.merge(mistake) }
      assert_response :unprocessable_content, mistake.inspect
      assert_select "dialog .form-errors li", 1
      assert @user.reload.authenticate(PASSWORD)
    end
  end

  test "deletes the account only after typing DELETE" do
    assert_no_difference("User.count") { delete account_url, headers: MODAL, params: { confirmation: "delete" } }
    assert_response :unprocessable_content
    assert_select "dialog .form-errors"

    delete account_url, params: { confirmation: "DELETE" }
    assert_redirected_to new_session_url
    assert_not User.exists?(@user.id)
    assert_empty GameSave.where(user_id: @user.id)
    assert_empty Mod.where(user_id: @user.id)
    assert User.exists?(users(:two).id)

    get account_url
    assert_redirected_to new_session_url
  end
end
