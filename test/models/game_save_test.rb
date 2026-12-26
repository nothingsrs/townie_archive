require "test_helper"

class GameSaveTest < ActiveSupport::TestCase
  test "new users get a default save" do
    user = User.create!(name: "Naika33", email_address: "fresh@example.com", password: "password123")
    assert_equal [ GameSave::DEFAULT_NAME ], user.game_saves.pluck(:name)
  end

  test "needs a name" do
    assert_not GameSave.new(user: users(:one), name: " ").valid?
  end

  test "starting season is optional" do
    assert GameSave.new(user: users(:one), name: "Test", starting_season: "").valid?
  end

  test "rejects an unknown season" do
    assert_not GameSave.new(user: users(:one), name: "Test", starting_season: "monsoon").valid?
  end
end
