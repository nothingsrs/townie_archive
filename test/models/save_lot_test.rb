require "test_helper"

class SaveLotTest < ActiveSupport::TestCase
  test "a new save gets its own copy of every lot" do
    game_save = users(:one).game_saves.create!(name: "Fresh start")

    assert_equal Lot.pluck(:name).sort, game_save.save_lots.pluck(:name).sort
    assert_equal lot_types(:residential), game_save.save_lots.find_by!(lot: lots(:crick_cabana)).lot_type
  end

  test "changing a lot leaves the original and other saves alone" do
    other = users(:one).game_saves.create!(name: "Other save")
    save_lots(:crick_cabana).update!(name: "Fen Cottage", lot_type: lot_types(:gym), value: 48_000)

    assert_equal "Crick Cabana", lots(:crick_cabana).reload.name
    assert_equal "Crick Cabana", other.save_lots.find_by!(lot: lots(:crick_cabana)).name
  end

  test "adding missing lots never makes duplicates" do
    assert_no_difference("SaveLot.count") { game_saves(:one).add_missing_lots }
    assert_difference("SaveLot.count", Lot.count) { game_saves(:two).add_missing_lots }
  end

  test "locked lots cannot be changed" do
    assert_not save_lots(:studio).update(name: "My studio")
  end

  test "value cannot be negative" do
    assert_not save_lots(:crick_cabana).update(value: -1)
  end

  test "value has a limit" do
    assert_not save_lots(:crick_cabana).update(value: 10_000_000_000)
  end

  test "deleting a save deletes its lots" do
    assert_difference("SaveLot.count", -2) { game_saves(:one).destroy! }
    assert Lot.exists?(lots(:crick_cabana).id)
  end
end
