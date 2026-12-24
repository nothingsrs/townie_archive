require "test_helper"

class RelationshipStatusTest < ActionDispatch::IntegrationTest
  setup do
    sign_in_as users(:one)
    @odessa = sims(:odessa) # an elder, she / her
    @alden = Sim.create!(game_save: @odessa.game_save, first_name: "Alden", last_name: "Hartwell", pronouns: "He / him", age: "elder")
  end

  test "the header shows the partner from the Relationships card, or Single" do
    get sim_url(@odessa)
    assert_select ".key-details dt", "Relationship status"
    assert_select ".key-details dd", "Single"

    Relationship.create!(sim: @odessa, other_sim: @alden, relationship_type: relationship_types(:spouse))
    get sim_url(@odessa)
    assert_select ".key-details dt", "Husband"
    assert_select ".key-details dd a[href='#{sim_path(@alden)}']", "Alden Hartwell"
    get sim_url(@alden)
    assert_select ".key-details dt", "Wife"
  end

  test "children don't show a status" do
    @odessa.update!(age: "child")
    get sim_url(@odessa)
    assert_select ".key-details dt", { text: "Relationship status", count: 0 }
  end

  test "the list and filter use relationships, and the form has no status menu" do
    Relationship.create!(sim: @odessa, other_sim: @alden, relationship_type: relationship_types(:spouse))
    get sims_url(relationship: "married")
    assert_select "tbody th", 2
    assert_select "td[data-label=Relationship]", "Married"

    get sims_url(relationship: "single")
    assert_select "tbody th", /Mira/

    get new_sim_url, headers: { "Turbo-Frame" => "modal" }
    assert_select "select[name='sim[relationship_status]']", 0
  end
end
