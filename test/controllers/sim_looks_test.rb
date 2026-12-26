require "test_helper"

class SimLooksTest < ActionDispatch::IntegrationTest
  MODAL = { "Turbo-Frame" => "modal" }.freeze

  setup do
    sign_in_as users(:one)
    @odessa = sims(:odessa)
    @mira = sims(:mira)
  end

  test "a Sim's page starts standard, and its look only changes that page" do
    get sim_url(@odessa)
    assert_select ".sim-page[data-colors=standard][data-background=dots][data-letters=cutout]", 1

    get edit_sim_look_url(@odessa), headers: MODAL
    assert_select "dialog input[type=radio]", 20
    assert_select "dialog input[checked][value=standard]", 1

    patch sim_look_url(@odessa), params: { sim: { look_colors: "grape", look_background: "stars", look_letters: "bubble", first_name: "Changed" } }
    assert_redirected_to sim_url(@odessa)
    assert_equal "Odessa", @odessa.reload.first_name

    get sim_url(@odessa)
    assert_select ".sim-page[data-colors=grape][data-background=stars][data-letters=bubble]", 1
    get sim_url(@mira)
    assert_select ".sim-page[data-colors=standard]", 1
  end

  test "a look that doesn't exist, or another player's Sim, is refused" do
    patch sim_look_url(@odessa), headers: MODAL, params: { sim: { look_colors: "plaid" } }
    assert_response :unprocessable_content
    patch sim_look_url(sims(:other_player)), params: { sim: { look_colors: "grape" } }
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
