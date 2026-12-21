require "test_helper"

class HouseholdTest < ActiveSupport::TestCase
  setup do
    @household = households(:willow_fen)
    @lot = save_lots(:crick_cabana)
  end

  test "can live on a home in the same save" do
    assert @household.update(save_lot: @lot)
    assert_equal @household, @lot.reload.household
  end

  test "can live nowhere" do
    @household.update!(save_lot: @lot)
    assert @household.update(save_lot: nil)
  end

  test "cannot share a lot with another household" do
    households(:vatore).update!(save_lot: @lot)
    assert_not @household.update(save_lot: @lot)
  end

  test "cannot live on a community lot or directly on a rental" do
    [ lot_types(:gym), lot_types(:rental) ].each do |type|
      @lot.update!(lot_type: type)
      assert_not @household.update(save_lot_id: @lot.id)
    end
  end

  test "cannot live in another save" do
    assert_not households(:other_player).update(save_lot: @lot)
  end

  test "funds and generation have limits" do
    assert_not @household.update(funds: -1)
    assert_not @household.update(funds: 10_000_000_000)
    assert_not @household.update(generation: 0)
  end

  test "gallery link must be a web address" do
    assert_not @household.update(gallery_url: "javascript:alert(1)")
    assert @household.update(gallery_url: "https://www.ea.com/games/the-sims/the-sims-4/gallery")
    assert @household.update(gallery_url: "")
    assert_nil @household.gallery_url
  end

  test "filters can be combined" do
    @household.update!(save_lot: @lot)
    all = game_saves(:one).households

    assert_equal [ @household ], all.matching(q: "fen", home: "yes", world: worlds(:willow_creek).id)
    assert_equal [ households(:vatore) ], all.matching(ea_family: "yes", generation: "1")
    assert_empty all.matching(q: "100%")
  end

  test "deleting a household removes its pets and frees its lot" do
    @household.update!(save_lot: @lot)

    assert_difference("Pet.count", -1) { @household.destroy! }
    assert_nil @lot.reload.household
  end

  test "deleting a save deletes its households" do
    @household.update!(save_lot: @lot)
    assert_difference("Household.count", -2) { game_saves(:one).destroy! }
  end

  test "type follows its Sims and pets, not counting small pets" do
    household = households(:vatore)
    household.roommates = false
    assert_nil household.household_type

    { 1 => "single", 2 => "small", 4 => "small", 5 => "large" }.each do |size, type|
      add_sims(household, size - household.sims.count)
      household.pets.find_or_create_by!(name: "Biscuit", species: "small_pet")
      household.reload

      assert_equal type, household.household_type
      assert_includes Household.of_type(type), household
      assert_equal 1, Household::TYPES.keys.count { |key| Household.of_type(key).exists?(household.id) }
    end

    household.update!(roommates: true)
    assert_equal "roommates", household.household_type
    assert_includes Household.of_type("roommates"), household
  end

  test "more than eight members is allowed, with a warning" do
    household = households(:vatore)
    add_sims(household, 8)
    assert_not household.reload.over_game_limit?

    household.pets.create!(name: "Rex", species: "dog")
    assert household.reload.over_game_limit?
    assert household.valid?
  end

  private

  def add_sims(household, count)
    count.times { |n| household.game_save.sims.create!(first_name: "Sim #{n}", household: household) }
  end
end
