require "test_helper"

class SimsControllerTest < ActionDispatch::IntegrationTest
  MODAL = { "Turbo-Frame" => "modal" }.freeze

  setup do
    sign_in_as users(:one)
    @sim = sims(:odessa)
    @household = households(:willow_fen)
  end

  test "adds a Sim and a new household at once" do
    get new_sim_url, headers: MODAL
    assert_select "option[value=new][selected]"

    post sims_url, params: { sim: { first_name: "Winona", last_name: "Marlowe", household_choice: "new", new_household_name: "The Marlowes" } }
    assert_equal "The Marlowes", Sim.find_by!(first_name: "Winona").household.name

    post sims_url, params: { sim: { first_name: "Pip", last_name: "Marlowe", household_choice: "new" } }
    assert_equal "Marlowe", Sim.find_by!(first_name: "Pip").household.name

    post sims_url, params: { sim: { first_name: "Solo", household_choice: "new" } }
    assert_equal "Solo", Sim.find_by!(first_name: "Solo").household.name

    assert_no_difference([ "Sim.count", "Household.count" ]) do
      post sims_url, headers: MODAL, params: { sim: { first_name: "", household_choice: "new" } }
    end
  end

  test "stats cards open the Sims they count" do
    sims(:mira).update!(age: "teen", career: careers(:education))
    # Odessa's husband, in her household, so the household counts below only change by one
    alden = Sim.create!(game_save: game_saves(:one), household: households(:willow_fen), first_name: "Alden", last_name: "Hartwell", age: "elder")
    Relationship.create!(sim: sims(:odessa), other_sim: alden, relationship_type: relationship_types(:spouse))
    get sims_url

    get css_select(".stat-link[aria-label^='Partnered: 2']").first["href"]
    assert_select "tbody th", 2
    get sims_url

    { "Occult" => "Odessa Hartwell", "Employed" => "Odessa Hartwell" }.each do |label, name|
      get css_select(".stat-link[aria-label^='#{label}: 1']").first["href"]
      assert_select "tbody th", 1
      assert_select "tbody th", /#{name}/
      get sims_url
    end

    get sims_url(household: "none")
    assert_select "tbody th", /Mira/
    assert_select "tbody th", 1
    get sims_url(household: "any")
    assert_select "tbody th", 2
  end

  test "lists and filters the Sims in the open save" do
    get sims_url
    assert_response :success
    assert_select "tbody th", 2
    assert_select ".stat-note", "50% of all Sims"

    get sims_url, params: { life_state: "occult", career: careers(:education).id }
    assert_select "tbody th", 1
    assert_select "option[selected]", 2
  end

  test "shows a message when there are no Sims" do
    Sim.destroy_all
    get sims_url
    assert_select ".empty-state strong", "No Sims yet"
  end

  test "shows a Sim with and without a household" do
    get sim_url(@sim)
    assert_response :success
    assert_select "h1", "Odessa Hartwell"
    assert_select ".facts dd", /Education/
    assert_select "dd a", "Willow Fen"

    get sim_url(sims(:mira))
    assert_select ".facts a", "Choose a household"
  end

  test "cannot see, change or delete another player's Sim" do
    other = sims(:other_player)

    get sim_url(other)
    assert_response :not_found
    patch sim_url(other), params: { sim: { first_name: "Mine" } }
    assert_response :not_found
    delete sim_url(other)
    assert_response :not_found
  end

  test "adds a Sim" do
    get new_sim_url, headers: MODAL
    assert_response :success

    post sims_url, headers: MODAL, as: :turbo_stream, params: { sim: { first_name: "Pip", age: "child" } }
    assert_select "turbo-stream[action=redirect][target='#{sim_path(Sim.find_by!(first_name: "Pip"))}']"
  end

  test "adding from a household goes back to it" do
    get new_sim_url(household: @household.id), headers: MODAL
    assert_select "select[name='sim[household_choice]'] option[selected]", "Willow Fen"
    assert_select "input[name=from_household]", 1

    post sims_url, params: { from_household: "yes", sim: { first_name: "Pip", household_id: @household.id } }
    assert_redirected_to household_url(@household)
  end

  test "keeps the pop-up open when the name is missing" do
    post sims_url, headers: MODAL, params: { sim: { first_name: "" } }
    assert_response :unprocessable_content
    assert_select "dialog .form-errors"
  end

  test "pronouns have suggestions, and take any other answer" do
    get new_sim_url, headers: MODAL
    assert_select "dialog input[name='sim[pronouns]'][role=combobox]", 1
    assert_equal Sim::PRONOUNS, css_select("dialog #pronoun-suggestions [role=option]").map(&:text)
    assert_select "datalist", 0

    post sims_url, params: { sim: { first_name: "Pip", age: "adult", pronouns: "Ze / zir" } }
    assert_equal "Ze / zir", Sim.find_by!(first_name: "Pip").pronouns
  end

  test "edits a Sim" do
    get edit_sim_url(@sim), headers: MODAL
    assert_select "dialog input[name='sim[first_name]']"
    assert_select "dialog select[name='sim[age]']", 0, "age and career change from The basics"

    patch sim_section_url(@sim, "basics"), params: { sim: { career_id: careers(:self_employed).id, occupation: "Florist" } }
    get sim_url(@sim)
    assert_select ".facts dd", /Florist\s+Self-Employed/
  end

  test "asks before deleting, then deletes" do
    get confirm_destroy_sim_url(@sim), headers: MODAL
    assert_select "dialog h2", "Delete Odessa Hartwell?"

    assert_difference("Sim.count", -1) { delete sim_url(@sim) }
    assert_redirected_to sims_url
  end

  test "shows clubs on the Sim page, and adds more" do
    get sim_url(@sim)
    assert_select ".row-list a", "Garden Society"
    assert_select ".chip", "Leader"

    club = game_saves(:one).clubs.create!(name: "Midnight Bakers")
    get new_sim_club_url(@sim), headers: MODAL
    assert_select "input[type=checkbox]", 1

    post sim_clubs_url(@sim), params: { club_ids: [ club.id, clubs(:other_player).id ] }
    assert_redirected_to sim_url(@sim)
    assert_equal [ "Garden Society", "Midnight Bakers" ], @sim.clubs.sorted("name").pluck(:name)
  end

  test "filters by club" do
    { any: 1, none: 1, clubs(:garden_society).id => 1, clubs(:other_player).id => 0 }.each do |club, count|
      get sims_url, params: { club: club }
      assert_select "tbody th", count
    end
  end
end
