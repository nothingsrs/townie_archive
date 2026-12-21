require "test_helper"

class DynastyTest < ActiveSupport::TestCase
  setup do
    @save = game_saves(:one)
    @dynasty = dynasties(:hartwell)
    @odessa = sims(:odessa)
    @mira = sims(:mira)
  end

  test "ideals that clash in the game can't be combined" do
    dynasty = dynasties(:hartwell)
    assert_not dynasty.update(ideals: %w[Caring Devious])
    assert_includes dynasty.errors.full_messages, "Caring and Devious can't be combined"
    assert dynasty.update(ideals: %w[Caring Jolly Bold])

    assert_equal %w[Hardworking Nature-Loving], Dynasty.clashes_with("Connoisseur")
    assert_empty Dynasty.clashes_with("Bold")
    assert_empty Dynasty::CLASHES.flatten - Dynasty::IDEALS
  end

  test "can start with or without a head" do
    assert_nil @save.dynasties.create!(name: "Marlowe Line").head
    assert_equal @mira, @save.dynasties.create!(name: "Blackthorn Heirs", head_id: @mira.id).head
  end

  test "the first head must be free and in the same save" do
    assert_not @save.dynasties.new(name: "Marlowe Line", head_id: @odessa.id).valid?
    assert_not @save.dynasties.new(name: "Marlowe Line", head_id: sims(:other_player).id).valid?
  end

  test "a Sim is in one dynasty at a time" do
    other = @save.dynasties.create!(name: "Marlowe Line")
    assert_not other.dynasty_memberships.new(sim: @odessa).valid?
    assert_equal [ @mira ], @save.sims.without_dynasty.to_a
  end

  test "Sims from another save cannot join" do
    assert_not @dynasty.dynasty_memberships.new(sim: sims(:other_player)).valid?
  end

  test "a new head or heir replaces the current one, only in their own dynasty" do
    pip = @save.sims.create!(first_name: "Pip")
    other = @save.dynasties.create!(name: "Marlowe Line", head_id: pip.id)
    mira = @dynasty.dynasty_memberships.create!(sim: @mira, role: "heir")

    mira.update!(role: "head")
    @dynasty.reload
    assert_equal @mira, @dynasty.head
    assert_nil @dynasty.heir
    assert @odessa.dynasty_membership.role_member?
    assert_equal pip, other.reload.head
  end

  test "there can be several outcasts" do
    @dynasty.dynasty_memberships.create!(sim: @mira, role: "outcast")
    assert dynasty_memberships(:odessa).update(role: "outcast")
    assert_equal 2, @dynasty.dynasty_memberships.role_outcast.count
  end

  test "generation is a whole number that starts at 1" do
    assert_equal 1, @save.dynasties.create!(name: "Marlowe Line").generation
    [ nil, 0, 1.5, 1000 ].each { |number| assert_not @dynasty.update(generation: number) }
    assert @dynasty.update(generation: 12)
  end

  test "prestige and unity go from 1 to 10" do
    assert_equal [ 1, 1 ], @save.dynasties.create!(name: "Marlowe Line").then { |dynasty| [ dynasty.prestige, dynasty.unity ] }
    assert_not @dynasty.update(prestige: 11)
    assert_not @dynasty.update(unity: 0)
  end

  test "up to three ideals and three skills, from the game's lists" do
    assert @dynasty.update(ideals: [ "Jolly", "", "Bold", "Jolly" ], skills: [ "Pottery" ])
    assert_equal %w[Bold Jolly], @dynasty.reload.ideals

    assert_not @dynasty.update(ideals: Dynasty::IDEALS.first(4))
    assert_not @dynasty.update(ideals: [ "Honor" ])
    assert_not @dynasty.update(skills: [ "Juggling" ])
  end

  test "an alliance goes both ways, and rules out a rivalry" do
    other = @save.dynasties.create!(name: "Marlowe Line")
    free = @save.dynasties.create!(name: "Ashford")

    [ [ @dynasty, other ], [ other, @dynasty ] ].each do |first, second|
      DynastyRelationship.create!(dynasty: first, other: second, kind: "ally").then do |pair|
        assert_equal [ other ], @dynasty.allies.to_a
        assert_equal [ @dynasty ], other.allies.to_a
        assert_empty @dynasty.rivals
        assert_equal [ free ], @dynasty.untied.to_a
        assert_not DynastyRelationship.new(dynasty: second, other: first, kind: "rival").valid?
        pair.destroy!
      end
    end
  end

  test "a dynasty cannot be tied to itself or to another save" do
    assert_not DynastyRelationship.new(dynasty: @dynasty, other: @dynasty, kind: "ally").valid?
    assert_not DynastyRelationship.new(dynasty: @dynasty, other: dynasties(:other_player), kind: "ally").valid?
  end

  test "deleting a dynasty deletes its relationships" do
    DynastyRelationship.create!(dynasty: @dynasty, other: @save.dynasties.create!(name: "Marlowe Line"), kind: "rival")
    assert_difference("DynastyRelationship.count", -1) { @dynasty.destroy! }
  end

  test "deleting the head keeps the dynasty" do
    @odessa.destroy!
    assert_nil @dynasty.reload.head
    assert_empty @dynasty.dynasty_memberships
  end

  test "sorts and searches" do
    empty = @save.dynasties.create!(name: "Ashford")
    assert_equal [ empty, @dynasty ], @save.dynasties.sorted("name").to_a
    assert_equal [ @dynasty, empty ], @save.dynasties.sorted("largest").to_a
    assert_equal [ @dynasty, empty ], @save.dynasties.sorted(nil).to_a, "highest prestige first"
    assert_equal [ @dynasty, empty ], @save.dynasties.sorted("unity").to_a

    { q: " hartwell ", ideal: "Caring", skill: "Gardening" }.each do |filter, value|
      assert_equal [ @dynasty ], @save.dynasties.matching(filter => value).to_a
    end
    assert_empty @save.dynasties.matching(ideal: "Bold")
  end

  test "deleting a save deletes its dynasties" do
    assert_difference("Dynasty.count", -1) { @save.destroy! }
  end
end
