require "test_helper"

class UnitTest < ActiveSupport::TestCase
  setup do
    @fen = households(:willow_fen)
    @vatore = households(:vatore)
    @lot = save_lots(:crick_cabana)
    @lot.update!(lot_type: lot_types(:rental))
    @unit = @lot.units.create!(name: "Unit 1")
  end

  test "can have a value, rent, lease, rating and rules" do
    assert @unit.update(value: 48_000, rent_per_day: 0, lease_days: 7, rating: 4, rules: [ "", "No Ghosts", "No Pets", "No Pets" ])
    assert_equal [ "No Pets", "No Ghosts" ], @unit.reload.rules

    { value: -1, rent_per_day: -1, lease_days: 0, rating: 6, rules: [ "No Fun" ] }.each do |field, wrong|
      assert_not @unit.reload.update(field => wrong), field
    end
  end

  test "only rentals have units" do
    @lot.update!(lot_type: lot_types(:residential))
    assert_not @lot.units.new(name: "Unit 2").save
  end

  test "each unit holds one household, and a rental holds several" do
    other = @lot.units.create!(name: "Unit 2")

    assert @fen.update(home_choice: "unit-#{@unit.id}")
    assert_not @vatore.update(home_choice: "unit-#{@unit.id}")
    assert @vatore.update(home_choice: "unit-#{other.id}")
    assert_equal 2, @lot.households.count
  end

  test "choosing a new resident moves the old one out" do
    @unit.update!(resident_id: @fen.id)
    @unit.update!(resident_id: @vatore.id)

    assert_equal @vatore, @unit.reload.household
    assert_nil @fen.reload.save_lot
  end

  test "another save's household cannot move in" do
    assert_not households(:other_player).update(home_choice: "unit-#{@unit.id}")
  end

  test "a rental uses the default owner until it has its own" do
    game_saves(:one).update!(default_rental_owner: @vatore)
    @lot.reload
    assert_equal @vatore, @lot.current_owner
    assert_includes @vatore.reload.owned_lots, @lot

    @lot.update!(owner: @fen)
    assert_equal @fen, @lot.current_owner
    assert_empty @vatore.owned_lots
  end

  test "an owner must be in the same save" do
    assert_not @lot.update(owner: households(:other_player))
    assert_not game_saves(:one).update(default_rental_owner: households(:other_player))
  end

  test "nothing changes if two households are sent to the same home" do
    @lot.units.create!(name: "Unit 2", resident_id: @vatore.id)
    @unit.update!(resident_id: @fen.id)
    home = game_saves(:one).save_lots.create!(lot: lots(:studio).dup.tap { |lot| lot.update!(name: "Spare") },
                                              lot_type: lot_types(:residential), name: "Spare")
    @lot.reload.lot_type = lot_types(:gym)
    moving = @lot.households_to_move_out

    assert_not @lot.save_and_move_out(moving, moving.to_h { |household| [ household.id.to_s, "lot-#{home.id}" ] })
    assert_equal [ @lot.id, @lot.id ], [ @fen.reload.save_lot_id, @vatore.reload.save_lot_id ]
  end

  test "deleting an owner or a save cleans up" do
    @unit.update!(resident_id: @fen.id)
    @lot.update!(owner: @vatore)
    @vatore.destroy!
    assert_nil @lot.reload.owner

    assert_difference("Unit.count", -1) { game_saves(:one).reload.destroy! }
  end

  test "units and owner are removed when a lot stops being a rental" do
    @lot.update!(owner: @vatore)
    @lot.update!(name: "Still a rental")
    assert_equal [ @unit ], @lot.units.reload.to_a
    assert_equal @vatore, @lot.owner

    @lot.update!(lot_type: lot_types(:gym))
    assert_empty @lot.reload.units
    assert_nil @lot.owner
    assert Household.exists?(@vatore.id)
  end
end
