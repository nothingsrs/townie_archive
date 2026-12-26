require "test_helper"

class DashboardPageTest < ActionDispatch::IntegrationTest
  setup { sign_in_as users(:one) }

  test "shows the stats for the open save" do
    get root_url

    assert_response :success
    assert_select "#totals dd", "2"
    assert_select "#population .legend li", minimum: 7
    assert_select "#households a", "Willow Fen"
    assert_select "#worlds-lots h3", "Residential lots by type"
  end

  test "is headed by the save's name, with a search that opens in the pop-up" do
    get root_url
    assert_select "h1[aria-label='Oakmere Legacy']", 1
    assert_select "form.dashboard-search[action='#{search_path}'][data-turbo-frame=modal] input[type=search][name=q]", 1

    get search_url, params: { q: "odessa" }, headers: { "Turbo-Frame" => "modal" }
    assert_select "dialog input[type=search][value=odessa]", 1
    assert_select "dialog a.search-result", minimum: 1
  end

  test "lists what to sort out, until it's done or dismissed" do
    get root_url
    assert_select ".sort-out strong", "1 Sim doesn't have a household"
    assert_select ".sort-out strong", "1 required mod or CC isn't installed"

    assert_select ".sort-out li", 2

    mods(:clutter).update!(installed: true)
    get root_url
    assert_select ".sort-out li", 1

    values = css_select(".sort-out input[type=hidden]").to_h { |input| [ input["name"], input["value"] ] }
    post dismissed_warnings_url, params: values.slice("key", "situation")
    get root_url
    assert_select ".sort-out", 0
  end

  test "getting started goes away once every step is done" do
    get root_url
    assert_select ".steps-done", "3 of 4 done"

    households(:willow_fen).update!(save_lot: save_lots(:crick_cabana))
    get root_url
    assert_select ".steps-done", 0
  end

  test "a blank save gets a welcome instead of empty charts" do
    Sim.destroy_all
    Household.destroy_all
    get root_url

    assert_response :success
    assert_select ".welcome h2", "Let's get Oakmere Legacy started!"
    assert_select ".steps-done", "1 of 4 done"
    assert_select "#population", 0
  end

  test "works with households but no Sims" do
    Sim.destroy_all
    get root_url

    assert_response :success
    assert_select "#population .empty-state strong", "No Sims yet"
  end
end
