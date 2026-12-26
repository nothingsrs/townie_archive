require "test_helper"

class ListsTest < ActionDispatch::IntegrationTest
  setup do
    sign_in_as users(:one)
    @save = game_saves(:one)
  end

  test "every name in a list opens its page" do
    { households_url => households(:willow_fen), sims_url => sims(:odessa), clubs_url => clubs(:garden_society),
      dynasties_url => dynasties(:hartwell), mods_url => mods(:cheat_menu) }.each do |address, record|
      get address
      assert_select "tbody th a[href='#{polymorphic_path(record)}']", record.name
      assert_select "#list form[data-turbo-frame]", 1
    end
  end

  test "choosing a filter changes the count along with the list" do
    get sims_url, params: { q: "odessa" }, headers: { "Turbo-Frame" => "sim-list" }
    assert_select "turbo-frame#sim-list [role=status]", "1 Sim"
    assert_select "tbody tr", 1
  end

  test "long lists get numbered pages that keep the filters" do
    60.times { |number| @save.sims.create!(first_name: "Pip #{number}") }
    get sims_url, params: { q: "pip", page: 4 }

    assert_select "[role=status]", "31 to 40 of 60"
    assert_select ".page-numbers strong[aria-current=page]", "4"
    assert_equal %w[Previous 1 3 5 6 Next], css_select(".page-numbers a").map(&:text)
    assert_select ".page-numbers a[href=?]", sims_path(q: "pip", page: 5), "5"
  end

  test "an empty result offers to clear the filters" do
    get clubs_url, params: { q: "nobody" }
    assert_select "[role=status]", "0 clubs"
    assert_select ".list-empty a[href='#{clubs_path}']", "Clear filters"
  end

  test "a club without a leader links to choosing one" do
    club = @save.clubs.create!(name: "Night Owls")
    get clubs_url
    assert_select "td a[href='#{edit_club_leader_path(club)}'][data-turbo-frame=modal]", "Choose a leader"
  end

  test "the worlds page searches in the pop-up, and shows a picture for the base game" do
    get worlds_url
    assert_select "form.world-search[action='#{search_path}'][data-turbo-frame=modal]", 1
    assert_select "#base-game .world-card img", 1
  end
end
