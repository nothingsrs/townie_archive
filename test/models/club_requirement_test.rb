require "test_helper"

class ClubRequirementTest < ActiveSupport::TestCase
  setup do
    @club = clubs(:garden_society)
    @odessa = sims(:odessa) # elder, spellcaster, single, education career, in a household with §98,000
    @mira = sims(:mira)     # teen, no career, no household
  end

  test "values must come from the game" do
    assert build("age:Teen").valid?
    assert build("career:Education").valid?
    assert build("trait:Bookworm").valid?

    assert_not build("age:Teen and older").valid?
    assert_not build("skill:Pottery", level: 2).valid?
    assert_not build("magic:Wand").valid?
    assert_not build("").valid?
  end

  test "only skills have a level" do
    assert build("skill:Gardening", level: 2).valid?
    assert_not build("skill:Gardening", level: 1).valid?
    assert_not build("skill:Gardening").valid?

    age = build("age:Teen", level: 5)
    age.save!
    assert_nil age.level
  end

  test "the same value only once" do
    build("skill:Gardening", level: 3).save!
    assert_not build("skill:Gardening", level: 5).valid?
  end

  test "any value of a type is enough, but every type counts" do
    build("age:Teen").save!
    assert_equal [ "age" ], @club.unmet_kinds(@odessa)

    build("age:Elder").save!
    assert_empty @club.reload.unmet_kinds(@odessa)
    assert_empty @club.unmet_kinds(@mira)

    build("career:Any career").save!
    assert_equal [ "career" ], @club.reload.unmet_kinds(@mira)
  end

  test "checks what Sims have" do
    assert_met "age:Elder", @odessa
    assert_unmet "age:Elder", @mira
    assert_met "career:Any career", @odessa
    assert_unmet "career:Any career", @mira
    assert_met "career:Education", @odessa
    assert_unmet "relationship:Married", @odessa
    assert_met "relationship:Not married", @odessa, @mira
    assert_met "life_state:Spellcaster", @odessa
    assert_unmet "life_state:Non-occult", @odessa
    assert_met "life_state:Non-occult", @mira
    assert_met "wealth:Middle class", @odessa
    assert_unmet "wealth:Poor", @odessa
  end

  test "married comes from a Spouse relationship" do
    alden = Sim.create!(game_save: @odessa.game_save, first_name: "Alden", age: "elder")
    Relationship.create!(sim: @odessa, other_sim: alden, relationship_type: relationship_types(:spouse))
    assert_met "relationship:Married", @odessa, alden
    assert_unmet "relationship:Not married", @odessa
  end

  test "wealth brackets match the game" do
    { 9_999 => "Poor", 10_000 => "Middle class", 500_000 => "Middle class", 500_001 => "Wealthy" }.each do |funds, value|
      @odessa.household.update!(funds: funds)
      met = ClubRequirement::WEALTH.keys.select { |key| build("wealth:#{key}").met_by?(@odessa) }
      assert_equal [ value ], met
    end
  end

  test "says nothing about what it can't check" do
    assert_nil build("wealth:Poor").met_by?(@mira)
    assert_nil build("celebrity:One star").met_by?(@odessa)

    build("celebrity:One star").save!
    assert_empty @club.unmet_kinds(@odessa)
  end

  test "a skill requirement is met at that level or higher" do
    assert_equal false, build("skill:Gardening", level: 4).met_by?(@odessa)
    SimSkill.create!(sim: @odessa, skill: skills(:gardening), level: 4)
    assert_equal true, build("skill:Gardening", level: 4).met_by?(@odessa.reload)
    assert_equal false, build("skill:Gardening", level: 5).met_by?(@odessa)
  end

  private

  def build(choice, level: nil)
    ClubRequirement.new(club: @club, choice: choice, level: level)
  end

  def assert_met(choice, *sims) = sims.each { |sim| assert_equal true, build(choice).met_by?(sim), choice }
  def assert_unmet(choice, *sims) = sims.each { |sim| assert_equal false, build(choice).met_by?(sim), choice }
end
