require "test_helper"

class DashboardBreakdownsTest < ActionDispatch::IntegrationTest
  MODAL = { "Turbo-Frame" => "modal" }.freeze

  setup { sign_in_as users(:one) }

  test "a short list has no Show all link" do
    get root_url
    assert_select ".show-all-link", 0
  end

  test "a long list links to the whole list, with nothing grouped as Other" do
    # Nine different life states is more than six rows plus the Other row
    Sim::LIFE_STATES.first(9).each { |state| game_saves(:one).sims.create!(first_name: state, life_state: state) }
    get root_url
    assert_select "a.show-all-link[href='#{dashboard_breakdown_path("life-states")}']", /Show all \d+ life states/

    get dashboard_breakdown_url("life-states"), headers: MODAL
    assert_select "dialog .bar-list li", Dashboard.new(game_saves(:one)).full("life-states").size
    assert_select "dialog .bar-list li", { text: /Other life states/, count: 0 }
  end

  test "dynasties by ideal shows the top six, with the rest in the pop-up" do
    # With Caring from the fixture, nine ideals in use, none that clash
    game_saves(:one).dynasties.create!(name: "Ashgrove", ideals: %w[Artistic Bold Caring])
    game_saves(:one).dynasties.create!(name: "Brightwater", ideals: %w[Connoisseur Diplomatic Mysterious])
    game_saves(:one).dynasties.create!(name: "Copperfield", ideals: %w[Hardworking Passionate Scholarly])
    total = Dashboard.new(game_saves(:one)).full("ideals").size
    assert_equal 9, total

    get root_url
    assert_select "a.show-all-link[href='#{dashboard_breakdown_path("ideals")}']", "Show all #{total} ideals"
    get dashboard_breakdown_url("ideals"), headers: MODAL
    assert_select "dialog .bar-list li", total
  end

  test "only known lists, and only in a pop-up" do
    get dashboard_breakdown_url("passwords"), headers: MODAL
    assert_response :not_found

    get dashboard_breakdown_url("careers")
    assert_redirected_to root_url
  end
end
