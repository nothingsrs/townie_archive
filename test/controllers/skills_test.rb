require "test_helper"

class SkillsTest < ActionDispatch::IntegrationTest
  MODAL = { "Turbo-Frame" => "modal" }.freeze

  setup do
    sign_in_as users(:one)
    @odessa = sims(:odessa) # an elder
  end

  test "a Sim with no skills gets an empty state" do
    get sim_url(@odessa)
    assert_select ".skills-card .empty-state a", "Add skills"
  end

  test "Change skills sets, changes and removes levels" do
    get edit_sim_section_url(@odessa, "skills"), headers: MODAL
    assert_select "dialog select[name='skill_levels[#{skills(:gardening).id}]']"
    assert_select "dialog select[name='skill_levels[#{skills(:potty).id}]']", 0 # a toddler skill
    assert_select "dialog .dialog-footer input[type=submit]", 1

    patch sim_section_url(@odessa, "skills"), params: { skill_levels: { skills(:gardening).id => "4", skills(:logic).id => "10", skills(:pottery).id => "" } }
    assert_redirected_to sim_url(@odessa)
    assert_equal [ [ "Logic", 10 ], [ "Gardening", 4 ] ], @odessa.reload.sim_skills.map { |row| [ row.skill.name, row.level ] }

    patch sim_section_url(@odessa, "skills"), params: { skill_levels: { skills(:gardening).id => "6", skills(:logic).id => "" } }
    assert_equal [ [ "Gardening", 6 ] ], @odessa.reload.sim_skills.map { |row| [ row.skill.name, row.level ] }
  end

  test "a level above the skill's top is refused" do
    patch sim_section_url(@odessa, "skills"), headers: MODAL, params: { skill_levels: { skills(:potty).id => "5", skills(:logic).id => "3" } }
    assert_response :unprocessable_content
    assert_select "dialog .form-errors", /can't be more than 3 for Potty/
    assert_empty @odessa.reload.sim_skills
  end

  test "the card shows the top five, with the rest in a pop-up" do
    %i[gardening pottery logic charisma cooking painting].each_with_index do |name, index|
      SimSkill.create!(sim: @odessa, skill: skills(name), level: index + 1)
    end

    get sim_url(@odessa)
    assert_select ".skills-card .skill-row", 5
    assert_select ".skills-card .skill-row strong", "Painting"
    assert_select ".skills-card .skill-row strong", { text: "Gardening", count: 0 }
    assert_select ".skills-card a", "Show all 6 skills"

    get sim_skills_url(@odessa), headers: MODAL
    assert_select "dialog .skill-row", 6
    assert_select "dialog .skill-row", /Level 1 of 10/
  end

  test "a skill the Sim's age can't learn gets a reminder, not a block" do
    SimSkill.create!(sim: @odessa, skill: skills(:potty), level: 2)
    get sim_url(@odessa)
    assert_select ".size-warning", /Potty isn't a skill elders can learn/
  end

  test "skills are copied with the save" do
    SimSkill.create!(sim: @odessa, skill: skills(:logic), level: 7)
    copy = SaveCopy.new(@odessa.game_save).tap { |save_copy| assert save_copy.save }.game_save
    assert_equal [ 7 ], SimSkill.where(sim: copy.sims).pluck(:level)
  end
end
