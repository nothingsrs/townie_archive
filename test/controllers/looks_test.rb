require "test_helper"

class LooksTest < ActionDispatch::IntegrationTest
  MODAL = { "Turbo-Frame" => "modal" }.freeze

  setup do
    sign_in_as users(:one)
    @odessa = sims(:odessa)
    @mira = sims(:mira)
  end

  test "a Sim's page starts standard, and its look only changes that page" do
    get sim_url(@odessa)
    assert_select ".look-page[data-colors=standard][data-background=dots][data-letters=highlighter]", 1

    get edit_sim_look_url(@odessa), headers: MODAL
    assert_select "dialog input[type=radio]", 21
    assert_select "dialog input[checked][value=standard]", 1

    patch sim_look_url(@odessa), params: { look: { look_colors: "grape", look_background: "stars", look_letters: "bubble", first_name: "Changed" } }
    assert_redirected_to sim_url(@odessa)
    assert_equal "Odessa", @odessa.reload.first_name

    get sim_url(@odessa)
    assert_select ".look-page[data-colors=grape][data-background=stars][data-letters=bubble]", 1
    get sim_url(@mira)
    assert_select ".look-page[data-colors=standard]", 1
  end

  test "a household's page has a look too" do
    household = households(:willow_fen)
    get household_url(household)
    assert_select ".look-page[data-colors=standard][data-letters=highlighter]", 1
    assert_select "a[href='#{edit_household_look_path(household)}']", "Change this page's look"

    get edit_household_look_url(household), headers: MODAL
    assert_select "dialog form[action='#{household_look_path(household)}'] input[type=radio]", 21

    patch household_look_url(household), params: { look: { look_colors: "ocean", look_letters: "cutout", name: "Changed" } }
    assert_redirected_to household_url(household)
    assert_equal [ "Willow Fen", "ocean" ], household.reload.then { |saved| [ saved.name, saved.look_colors ] }
    get household_url(household)
    assert_select ".look-page[data-colors=ocean][data-letters=cutout]", 1

    copy = SaveCopy.new(household.game_save).tap { |save_copy| assert save_copy.save }.game_save
    assert_equal "ocean", copy.households.find_by!(name: "Willow Fen").look_colors
    rows = SaveExport.new(household.game_save).tabs["Households"]
    assert_equal "Ocean, Dots, Cut-out", rows.find { |row| row.first == "Willow Fen" }[rows.first.index("Page look")]
  end

  test "a household's look comes back from an import" do
    user = users(:one)
    save = user.game_saves.create!(name: "Fresh save")
    user.update!(current_game_save: save)
    sheet = [ [ "Household name", "Page look" ], [ "Marlowe", "Grape, Stars, Bubble" ] ]
    Import.start(user, "tracker.xlsx", { "Households" => sheet.each.with_index(1).map { |cells, number| [ number, cells ] } }).plan.save!
    assert_equal %w[grape stars bubble], save.households.find_by!(name: "Marlowe").then { |home| [ home.look_colors, home.look_background, home.look_letters ] }
  end

  test "another player's household is refused" do
    other = users(:two).game_saves.first.households.create!(name: "Not yours")
    patch household_look_url(other), params: { look: { look_colors: "grape" } }
    assert_response :not_found
  end

  test "relationships come before the clubs, dynasty and business cards" do
    get sim_url(@odessa)
    titles = css_select(".look-page h2").map { |title| title.text.squish }
    assert_operator titles.index("Skills"), :<, titles.index("Relationships")
    assert_operator titles.index("Relationships"), :<, titles.index("Clubs")
    assert_operator titles.index("Relationships"), :<, titles.index("Mods & CC")
  end

  test "a look that doesn't exist, or another player's Sim, is refused" do
    patch sim_look_url(@odessa), headers: MODAL, params: { look: { look_colors: "plaid" } }
    assert_response :unprocessable_content
    patch sim_look_url(sims(:other_player)), params: { look: { look_colors: "grape" } }
    assert_response :not_found
  end

  test "looks come along when a save is copied, exported and imported" do
    @odessa.update!(look_colors: "sunset", look_letters: "handwritten")
    copy = SaveCopy.new(@odessa.game_save).tap { |save_copy| assert save_copy.save }.game_save
    assert_equal "sunset", copy.sims.find_by!(first_name: "Odessa").look_colors

    rows = SaveExport.new(@odessa.game_save).tabs["Sims"]
    looks = rows.drop(1).to_h { |row| [ row.first, row[rows.first.index("Page look")] ] }
    assert_equal({ "Odessa" => "Sunset, Dots, Handwritten", "Mira" => nil }, looks)

    user = users(:one)
    save = user.game_saves.create!(name: "Fresh save")
    user.update!(current_game_save: save)
    sheet = [ [ "First name", "Page look" ], [ "Pip", "Sunset, Dots, Handwritten" ], [ "Wren", "Plaid" ] ]
    Import.start(user, "tracker.xlsx", { "Sims" => sheet.each.with_index(1).map { |cells, number| [ number, cells ] } }).plan.save!
    assert_equal %w[sunset dots handwritten], save.sims.find_by!(first_name: "Pip").then { |pip| [ pip.look_colors, pip.look_background, pip.look_letters ] }
    assert_equal "standard", save.sims.find_by!(first_name: "Wren").look_colors
  end

  test "the webring goes round the household, or the whole save for a Sim living alone" do
    get sim_url(@odessa) # alone in Willow Fen, so the ring is Mira and Odessa
    assert_select ".webring p", /belongs to the #{@odessa.game_save.name} webring/
    assert_select ".webring a[rel=next][href='#{sim_path(@mira)}']", "Next: Mira"

    alden = Sim.create!(game_save: @odessa.game_save, household: @odessa.household, first_name: "Alden")
    cosima = Sim.create!(game_save: @odessa.game_save, household: @odessa.household, first_name: "Cosima")
    get sim_url(@odessa)
    assert_select ".webring p", /belongs to the Willow Fen webring/
    assert_select ".webring a[rel=prev][href='#{sim_path(cosima)}']", "Previous: Cosima"
    assert_select ".webring a[rel=next][href='#{sim_path(alden)}']", "Next: Alden"
  end

  test "Random Sim opens someone else in the same save" do
    get random_sim_url(@odessa)
    assert_redirected_to sim_url(@mira)
    @mira.destroy
    get random_sim_url(@odessa)
    assert_redirected_to sim_url(@odessa)
  end
end
