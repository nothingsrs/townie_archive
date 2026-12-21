require "test_helper"

class SeedsTest < ActiveSupport::TestCase
  test "seeds load every world and lot, and can be run twice" do
    2.times { Rails.application.load_seed }

    assert_equal 30, World.count
    assert_equal 89, Neighbourhood.count
    assert_equal 49, LotType.count
    assert_equal 402, Lot.count
    assert_equal 59, Career.count
    assert_equal 98, Aspiration.count
    assert_equal 189, Activity.count
    assert_equal 65, Skill.count
    assert_equal 79, Trait.count
    assert_equal 402, game_saves(:one).save_lots.count
  end
end
