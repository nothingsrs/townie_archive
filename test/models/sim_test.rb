require "test_helper"

class SimTest < ActiveSupport::TestCase
  setup { @sim = sims(:odessa) }

  test "only a first name is required" do
    assert game_saves(:one).sims.new(first_name: "Pip").valid?
    assert_not game_saves(:one).sims.new(last_name: "Fen").valid?
    assert_equal "Mira", sims(:mira).name
  end

  test "pronouns can be anything" do
    assert @sim.update(pronouns: "Ze / zir")
  end

  test "relationship status doesn't apply to children" do
    @sim.update!(age: "child", relationship_status: "married")
    assert @sim.not_applicable?
  end

  test "a typed-in job is only kept for the self-employed" do
    @sim.update!(occupation: "Florist")
    assert_nil @sim.occupation
    @sim.update!(career: careers(:self_employed), occupation: "Florist")
    assert_equal "Florist", @sim.occupation
  end

  test "life state must be one from the game" do
    assert_not @sim.update(life_state: "Robot")
  end

  test "cannot join a household in another save" do
    assert_not @sim.update(household: households(:other_player))
  end

  test "filters can be combined" do
    all = game_saves(:one).sims

    assert_equal [ @sim ], all.matching(q: "odessa hart", age: "elder", life_state: "occult")
    assert_equal [ @sim ], all.matching(career: careers(:education).id.to_s, relationship: "partnered")
    assert_equal [ sims(:mira) ], all.matching(career: "none", life_state: "Sim")
  end

  test "deleting a household keeps its Sims" do
    households(:willow_fen).destroy!
    assert_nil @sim.reload.household
  end

  test "deleting a save deletes its Sims" do
    assert_difference("Sim.count", -2) { game_saves(:one).destroy! }
  end
end
