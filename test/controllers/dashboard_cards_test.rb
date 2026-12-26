require "test_helper"

class DashboardCardsTest < ActionDispatch::IntegrationTest
  setup do
    sign_in_as users(:one)
    @save = game_saves(:one)
    @odessa, @mira = sims(:odessa), sims(:mira) # an elder and a teen
  end

  test "traits, skills and activities, with Show all once more than six traits are used" do
    @odessa.update!(trait_ids: traits(:bookworm, :cheerful, :good, :loner, :wise).map(&:id))
    @mira.update!(age: "teen", trait_ids: traits(:cheerful, :evil, :clingy_toddler).map(&:id))
    SimSkill.create!(sim: @odessa, skill: skills(:logic), level: 10)
    SimSkill.create!(sim: @mira, skill: skills(:logic), level: 3)
    get root_url

    assert_select ".card", /Most common traits.*Top 6 of 7 Personality\/CAS traits.*Cheerful\s*2/m
    assert_select "a.show-all-link", "Show all 7 traits"
    assert_select ".card", /Most-learned skills.*1 Sim has maxed a skill.*Logic\s*2/m
    assert_select ".card", /Kids and teens by activity.*1 child or teen.*No activity/m
  end

  test "most connected Sims and small businesses" do
    Relationship.create!(sim: @odessa, other_sim: @mira, relationship_type: relationship_types(:child))
    @odessa.small_businesses.create!(game_save: @save, name: "Silver Thread", kind: "Tailor")
    get root_url

    assert_select ".card", /Most connected Sims/ do
      assert_select "a[href='#{sim_path(@odessa)}']", "Odessa Hartwell"
    end
    assert_select ".business-list li", /Silver Thread.*Tailor.*Odessa Hartwell/m
  end

  test "To sort out lists clubs without a leader and dynasties without a head" do
    get root_url
    assert_select ".sort-out", { text: /leader|head/, count: 0 }

    @save.clubs.create!(name: "Night Owls")
    @save.dynasties.create!(name: "Ashgrove")
    get root_url
    assert_select ".sort-out li", /1 club doesn.t have a leader/
    assert_select ".sort-out li", /1 dynasty doesn.t have a head/
  end

  test "rentals get their own row of numbers" do
    get root_url
    assert_select ".stat dt", { text: "Rental units", count: 0 }

    lot = save_lots(:crick_cabana)
    lot.update!(lot_type: lot_types(:rental))
    occupied = lot.units.create!(name: "Unit 1")
    lot.units.create!(name: "Unit 2")
    households(:willow_fen).update!(home_choice: "unit-#{occupied.id}")
    get root_url

    assert_select ".stat", /Rental units\s*2\s*across 1 rental/
    assert_select ".stat", /Occupied units\s*1/
    assert_select ".stat", /Vacant units\s*1/
  end

  test "the jump links stay at the top" do
    get root_url
    assert_select "nav.jump-links.dashboard-jumps[data-controller=jump-links] a[data-jump-links-target=link]", DashboardHelper::DASHBOARD_SECTIONS.size
  end

  test "the buttons can be downloaded, on the dashboard and the landing page" do
    get root_url
    assert_select ".site-buttons a[download][href$='.png'] img", 4
    get sims_url
    assert_select ".site-buttons", 0

    sign_out
    get root_url
    assert_select ".site-buttons a[download][href$='.png'] img", 4
  end

  test "long numbers tell the stickies how long they are, so they fit on one line" do
    @save.households.update_all(funds: 0)
    households(:willow_fen).update_columns(funds: 730_325)
    get root_url
    assert_select ".scrap[style='--chars: 8'] dd", "§730,325"
  end

  test "each button comes with code that links back" do
    get root_url
    assert_select "#button-codes li", 4
    codes = css_select("#button-codes code").map(&:text)
    assert_equal %(<a href="https://towniearchive.com"><img src="https://towniearchive.com/buttons/townie-archive.png" alt="Townie Archive" width="88" height="31"></a>), codes.first
    assert_includes codes.last, %(href="#{Site::MAKER_URL}")
    assert_equal codes, css_select("#button-codes li").map { |row| row["data-clipboard-text-value"] }
    codes.each { |code| assert_path_exists Rails.public_path.join(code[%r{/(buttons/[a-z-]+\.png)}, 1]) }
  end
end
