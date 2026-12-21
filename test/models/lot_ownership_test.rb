require "test_helper"

class LotOwnershipTest < ActiveSupport::TestCase
  setup do
    @fen = households(:willow_fen)
    @vatore = households(:vatore)
    @lot = save_lots(:crick_cabana)
    @types = LotType::BUSINESSES.index_with { |name| LotType.create!(name: name, category: "Businesses") }
  end

  test "a household can own every kind of business lot" do
    @types.each_value do |type|
      @lot.update!(lot_type: type)
      @lot.update!(owner: @fen)
      assert_equal @fen, @lot.reload.current_owner
      assert_equal [ @lot ], @fen.owned_lots.to_a
    end
  end

  test "businesses never use the default rental owner" do
    game_saves(:one).update!(default_rental_owner: @vatore)
    @lot.update!(lot_type: @types["Restaurant"])

    assert_nil @lot.reload.current_owner
    assert_empty @vatore.reload.owned_lots
  end

  test "the default rental owner can also own businesses" do
    game_saves(:one).update!(default_rental_owner: @vatore)
    @lot.update!(lot_type: @types["Vet Clinic"], owner: @vatore)
    assert_equal [ @lot ], @vatore.reload.owned_lots.to_a
  end

  test "other lots can't have an owner, and a venue belongs to a Sim instead" do
    venue = LotType.create!(name: LotType::VENUE, category: "Businesses")

    [ lot_types(:gym), venue ].each do |type|
      @lot.update!(lot_type: type, owner: @fen)
      assert_nil @lot.reload.owner
    end
  end

  test "changing the type clears the owner, even from one business to another" do
    @lot.update!(lot_type: @types["Retail"], owner: @fen)
    @lot.update!(name: "Corner shop")
    assert_equal @fen, @lot.reload.owner

    @lot.update!(lot_type: @types["Restaurant"])
    assert_nil @lot.reload.owner
  end
end
