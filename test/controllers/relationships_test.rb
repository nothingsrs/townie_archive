require "test_helper"

class RelationshipsTest < ActionDispatch::IntegrationTest
  MODAL = { "Turbo-Frame" => "modal" }.freeze

  setup do
    sign_in_as users(:one)
    @odessa = sims(:odessa) # an elder, she / her
    @mira = sims(:mira)     # a teen, no pronouns
    @alden = Sim.create!(game_save: @odessa.game_save, first_name: "Alden", last_name: "Hartwell", pronouns: "He / him", age: "elder")
  end

  test "a Sim with no relationships gets an empty state" do
    get sim_url(@odessa)
    assert_select ".relationships .empty-state a", "Add relationship"
  end

  test "step one lists the other Sims in the save" do
    get new_sim_relationship_url(@odessa), headers: MODAL
    assert_select "dialog input[name=other_sim_id][value='#{@mira.id}']"
    assert_select "dialog input[name=other_sim_id][value='#{@alden.id}']"
    assert_select "dialog input[name=other_sim_id][value='#{@odessa.id}']", 0
    assert_select "dialog input[name=other_sim_id][value='#{sims(:other_player).id}']", 0
  end

  test "a relationship shows on both pages, with labels for each Sim's pronouns" do
    get new_sim_relationship_url(@odessa, other_sim_id: @alden.id), headers: MODAL
    assert_select "dialog option", "Husband"
    assert_select %(dialog option[data-hint="Odessa shows on Alden's page as his wife."])

    post sim_relationships_url(@odessa), params: { other_sim_id: @alden.id, relationship_type_id: relationship_types(:spouse).id }
    assert_redirected_to sim_url(@odessa)

    get sim_url(@odessa)
    assert_select ".relationship-group", /Romance.*Alden Hartwell.*Husband/m
    get sim_url(@alden)
    assert_select ".relationship-group", /Romance.*Odessa Hartwell.*Wife/m
  end

  test "Sims without she or he pronouns get the plain label" do
    Relationship.create!(sim: @odessa, other_sim: @mira, relationship_type: relationship_types(:child))
    get sim_url(@odessa)
    assert_select ".relationships .photo-note", "Child"
    assert_select ".relationships a[aria-label='Change relationship with Mira']", "Change"
    get sim_url(@mira)
    assert_select ".relationships .photo-note", "Mother"
  end

  test "each kind opens and closes, and keeps everyone past four behind a link" do
    6.times do |number|
      friend = Sim.create!(game_save: @odessa.game_save, first_name: "Friend #{number}", age: "elder")
      Relationship.create!(sim: @odessa, other_sim: friend, relationship_type: relationship_types(:best_friend))
    end
    get sim_url(@odessa)
    assert_select "details.relationship-group[open] > summary span", "6"
    assert_select ".relationship-group > .photos .photo", 4
    assert_select ".more-photos:not([open]) .photo", 2
    assert_select ".more-photos .when-closed", "Show 2 more"
  end

  test "a pair has one relationship of each kind" do
    Relationship.create!(sim: @odessa, other_sim: @alden, relationship_type: relationship_types(:sibling))
    family = Relationship.new(sim: @alden, other_sim: @odessa, relationship_type: relationship_types(:parent))
    assert_not family.valid?
    assert Relationship.new(sim: @alden, other_sim: @odessa, relationship_type: relationship_types(:best_friend)).valid?

    get new_sim_relationship_url(@odessa, other_sim_id: @alden.id), headers: MODAL
    assert_select "dialog input#kind-family[disabled]"
    assert_select "dialog input#kind-friendship[checked]"
  end

  test "labels outside the game's ages save with a reminder" do
    teen = Sim.create!(game_save: @odessa.game_save, first_name: "Juno", age: "teen")
    Relationship.create!(sim: teen, other_sim: @mira, relationship_type: relationship_types(:spouse))

    get sim_url(@mira)
    assert_select ".size-warning", /Spouse isn't a relationship for teens in the game/
    get new_sim_relationship_url(@mira, other_sim_id: teen.id), headers: MODAL
    assert_select "dialog input#kind-romance[disabled]" # they already have one
  end

  test "no romance for children, or between a teen and an adult" do
    assert_not Relationship.new(sim: @odessa, other_sim: @mira, relationship_type: relationship_types(:partner)).valid?
    child = Sim.create!(game_save: @odessa.game_save, first_name: "Posy", age: "child")
    assert_not Relationship.new(sim: child, other_sim: Sim.create!(game_save: @odessa.game_save, first_name: "Wren", age: "child"),
                                relationship_type: relationship_types(:partner)).valid?
    assert Relationship.new(sim: child, other_sim: @odessa, relationship_type: relationship_types(:best_friend)).valid?

    get new_sim_relationship_url(@odessa, other_sim_id: @mira.id), headers: MODAL
    assert_select "dialog input#kind-romance[disabled]"
  end

  test "Change relationship works from either Sim's page, within the same kind" do
    relationship = Relationship.create!(sim: @odessa, other_sim: @mira, relationship_type: relationship_types(:child))

    get edit_sim_relationship_url(@mira, relationship), headers: MODAL
    assert_select "dialog label", "Odessa is Mira's"
    assert_select "dialog option[selected]", "Mother"
    assert_select "dialog option", { text: "Friend", count: 0 }

    patch sim_relationship_url(@mira, relationship), params: { relationship_type_id: relationship_types(:grandparent).id }
    assert_redirected_to sim_url(@mira)
    get sim_url(@odessa)
    assert_select ".relationships .photo-note", "Grandchild"

    patch sim_relationship_url(@mira, relationship), headers: MODAL, params: { relationship_type_id: relationship_types(:friend).id }
    assert_response :unprocessable_content
  end

  test "removing takes it off both pages" do
    relationship = Relationship.create!(sim: @odessa, other_sim: @alden, relationship_type: relationship_types(:spouse))
    patch sim_relationship_url(@alden, relationship), params: { remove: "1" }
    assert_redirected_to sim_url(@alden)
    assert_not Relationship.exists?(relationship.id)
  end

  test "relationships go with a deleted Sim, and come along when the save is copied" do
    Relationship.create!(sim: @odessa, other_sim: @alden, relationship_type: relationship_types(:spouse))
    copy = SaveCopy.new(@odessa.game_save).tap { |save_copy| assert save_copy.save }.game_save
    assert_equal 1, Relationship.where(sim: copy.sims).count

    assert_difference("Relationship.count", -1) { @alden.destroy }
  end

  test "another player's Sim can't be used" do
    post sim_relationships_url(@odessa), params: { other_sim_id: sims(:other_player).id, relationship_type_id: relationship_types(:friend).id }
    assert_response :not_found
  end
end
