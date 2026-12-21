require "test_helper"

class DashboardTest < ActiveSupport::TestCase
  setup { @dashboard = Dashboard.new(game_saves(:one)) }

  test "counts only this save" do
    assert_equal 2, @dashboard.sim_count
    assert_equal 2, @dashboard.household_count
    assert_not @dashboard.blank?
    assert Dashboard.new(users(:one).game_saves.create!(name: "Fresh start")).blank?
  end

  test "every grouping adds up to the total" do
    assert_equal 2, @dashboard.sims_by_age.sum(&:last)
    assert_equal 2, @dashboard.sims_by_life_state.sum(&:last)
    assert_equal 2, @dashboard.sims_by_pronouns.sum(&:last)
    assert_equal 2, @dashboard.sims_by_career.sum(&:last)
    assert_equal 2, @dashboard.households_by_type.sum(&:last)
    assert_equal 2, @dashboard.households_by_wealth.sum(&:last)
  end

  test "wealth brackets meet without gaps or overlaps" do
    household = households(:willow_fen)

    { 0 => "Under §50k", 49_999 => "Under §50k", 50_000 => "§50k–99k", 99_999 => "§50k–99k",
      100_000 => "§100k–249k", 250_000 => "§250k and above" }.each do |funds, bracket|
      household.update!(funds: funds)
      filled = @dashboard.households_by_wealth.select { |name, count| count.positive? && name != "Funds not set" }
      assert_equal [ [ bracket, 1 ] ], filled
    end
  end

  test "small groups are added together" do
    Sim::LIFE_STATES.each { |state| game_saves(:one).sims.create!(first_name: state, life_state: state) }
    rows = @dashboard.sims_by_life_state

    assert_equal Dashboard::MAX_ROWS + 1, rows.size
    assert_equal "Other life states", rows.last.first
    assert_equal game_saves(:one).sims.count, rows.sum(&:last)
  end

  test "lots, builds and values" do
    save_lots(:crick_cabana).update!(build_status: "completed", value: 48_000)
    households(:willow_fen).update!(save_lot: save_lots(:crick_cabana))

    assert_equal [ 1, 0, 1, 0 ], [ @dashboard.residential_count, @dashboard.community_count,
                                   @dashboard.occupied_count, @dashboard.unoccupied_count ]
    assert_equal [ [ "Willow Creek", 1, 1 ] ], @dashboard.builds_by_world
    assert_equal [ [ "Willow Creek", 48_000 ] ], @dashboard.average_value_by_world
  end

  test "richest households come first, leaving out those without funds" do
    households(:vatore).update!(funds: 100_000)
    assert_equal [ households(:vatore), households(:willow_fen) ], @dashboard.richest_households.to_a
    households(:vatore).update!(funds: nil)
    assert_equal [ households(:willow_fen) ], @dashboard.richest_households.to_a
  end
end
