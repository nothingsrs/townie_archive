require "test_helper"

class LooksTest < ActionDispatch::IntegrationTest
  MODAL = { "Turbo-Frame" => "modal" }.freeze

  setup do
    sign_in_as users(:one)
    @odessa = sims(:odessa)
    @mira = sims(:mira)
  end

  test "the whole website starts standard, and a theme changes every page" do
    [ root_url, sims_url, sim_url(@odessa) ].each do |address|
      get address
      assert_select "body.look-page[data-colors=standard][data-background=dots][data-letters=highlighter]", 1
    end

    get edit_look_url, headers: MODAL
    assert_select "dialog input[type=radio]", 33
    assert_select "dialog input[checked][value=standard]", 1

    patch look_url, params: { look: { look_colors: "grape", look_background: "stars", look_letters: "bubble", admin: true } }, headers: { "Referer" => sims_url }
    assert_redirected_to sims_url
    assert_not users(:one).reload.admin?

    [ root_url, clubs_url, sim_url(@odessa), household_url(households(:willow_fen)), account_url, help_url ].each do |address|
      get address
      assert_select "body[data-colors=grape][data-background=stars][data-letters=bubble]", 1
    end
  end

  test "the Appearance card has the theme, and light or dark" do
    get clubs_url
    assert_select ".appearance-card a[href='#{edit_look_path}'][data-turbo-frame=modal]", "Change theme"
    assert_select ".appearance-card button[name=theme]", 2
  end

  test "a theme belongs to one player, and visitors get the standard one" do
    users(:one).update!(look_colors: "forest")
    sign_out
    get help_url
    assert_select "body[data-colors=standard]", 1

    sign_in_as users(:two)
    get root_url
    assert_select "body[data-colors=standard]", 1
  end

  test "the newer themes save, and the banner's colors are part of the page" do
    patch look_url, params: { look: { look_colors: "cyberpunk", look_background: "clouds", look_letters: "3d" } }
    get root_url
    assert_select "body[data-colors=cyberpunk][data-background=clouds][data-letters='3d']", 1
    assert_select ".site-banner .banner-shape", 3
  end

  test "a theme that doesn't exist is refused" do
    patch look_url, headers: MODAL, params: { look: { look_colors: "plaid" } }
    assert_response :unprocessable_content
    assert_equal "standard", users(:one).reload.look_colors
  end

  test "changing the theme needs an account" do
    sign_out
    patch look_url, params: { look: { look_colors: "grape" } }
    assert_redirected_to new_session_url
  end

  test "relationships come before the clubs, dynasty and business cards" do
    get sim_url(@odessa)
    titles = css_select(".app-main h2").map { |title| title.text.squish }
    assert_operator titles.index("Skills"), :<, titles.index("Relationships")
    assert_operator titles.index("Relationships"), :<, titles.index("Clubs")
    assert_operator titles.index("Relationships"), :<, titles.index("Mods & CC")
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
