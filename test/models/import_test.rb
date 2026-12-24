require "test_helper"

class ImportTest < ActiveSupport::TestCase
  setup do
    @user = users(:one)
    @save = @user.game_saves.create!(name: "Fresh save")
    @user.update!(current_game_save: @save)
  end

  test "an imported dynasty can't have ideals that clash" do
    tabs = tabs_of(game_saves(:one))
    ideals = tabs["Dynasties"].first.index("Ideals")
    tabs["Dynasties"].last[ideals] = "Caring; Devious; Bold"
    plan = import_tabs(tabs).plan

    assert(plan.problems.any? { |problem| problem.text.start_with?("Devious can't be combined with Caring") })
    plan.save!
    assert_equal %w[Bold Caring], @save.dynasties.sole.ideals
  end

  test "matches a player's own headings" do
    import = start("Alive" => [ %w[Name Type Family Mood Age], [ "Odessa Van Hartwell", "Spellcaster", "Willow Fen", "Happy", "elder" ] ])

    assert_equal "sims", import.tabs.first["kind"]
    assert_equal [ "full_name", "life_state", "household", nil, "age" ], import.tabs.first["columns"]

    import.plan.save!
    odessa = @save.sims.sole
    assert_equal [ "Odessa", "Van Hartwell", "Spellcaster", "elder" ], [ odessa.first_name, odessa.last_name, odessa.life_state, odessa.age ]
    assert_equal "Willow Fen", odessa.household.name
  end

  test "brings in households with their homes, Sims and pets" do
    @save.save_lots.find_by!(lot: lots(:crick_cabana)).update!(lot_type: lot_types(:rental))
    start(
      "Households" => [ [ "Household name", "World", "Lot", "Unit", "Funds", "Roommates" ], [ "Willow Fen", "Willow Creek", "crick cabana", "Unit 1", "\u00A798,000", "Yes" ] ],
      "Sims" => [ [ "First name", "Age", "Relationship status", "Career", "Household" ],
                  [ "Winona", "Adult", "Married", "Education", "willow fen" ], [ "Pip", "Child", nil, nil, "Willow Fen" ], [ "Mira", nil, nil, "No career", nil ] ],
      "Pets" => [ [ "Pet name", "Species", "Household" ], [ "Clover", "Dog", "Willow Fen" ], [ "Mochi", "Cat", "New family" ] ]
    ).tap { |import| assert_empty import.plan.problems }.plan.save!

    fen = @save.households.find_by!(name: "Willow Fen")
    assert_equal [ "Crick Cabana", "Unit 1", 98_000, true ], [ fen.save_lot.name, fen.unit.name, fen.funds, fen.roommates ]
    assert_equal %w[Pip Winona], fen.sims.map(&:first_name).sort
    # Relationship status comes from relationships now, so that column is skipped
    assert_equal [ "Single", "Education" ], @save.sims.find_by!(first_name: "Winona").then { |sim| [ sim.relationship_status, sim.career.name ] }
    assert_equal [ "young_adult", nil, nil ], @save.sims.find_by!(first_name: "Mira").then { |sim| [ sim.age, sim.career, sim.household ] }
    assert_equal [ "Mochi" ], @save.households.find_by!(name: "New family").pets.map(&:name)
  end

  test "one fix covers every row with the same mistake" do
    import = start("Sims" => [ [ "First name", "Age" ], %w[Odessa Old], %w[Mira old], [ nil, "Teen" ] ])
    age, missing = import.plan.problems

    assert_equal [ "Sims, row 2", "Sims, row 3" ], age.rows
    assert_includes age.options, "Elder"
    assert_match(/row 4/, missing.title)
    assert_equal 2, import.plan.sims.size

    import.fix(age.key, "Elder")
    import.fix(missing.key, "Pip")
    assert_empty import.plan.problems
    import.plan.save!
    assert_equal({ "elder" => 2, "teen" => 1 }, @save.sims.group(:age).count)
  end

  test "what's already in the save is skipped, unless the player says otherwise" do
    home = @save.households.create!(name: "Willow Fen", funds: 5)
    home.sims.create!(game_save: @save, first_name: "Odessa")
    home.pets.create!(name: "Clover", species: "dog")
    import = start(
      "Households" => [ [ "Household name", "Funds" ], [ "Willow fen", "9" ] ],
      "Sims" => [ [ "First name", "Household" ], [ "Odessa", "Willow Fen" ], [ "Winona", "Willow Fen" ] ],
      "Pets" => [ [ "Pet name", "Species", "Household" ], [ "Clover", "Dog", "Willow Fen" ] ]
    )

    assert_equal [ 0, 1, 0, 3 ], [ import.plan.households, import.plan.sims, import.plan.pets, import.plan.problems ].map(&:size)
    import.plan.save!
    assert_equal [ 5, 2 ], [ home.reload.funds, home.sims.count ]

    import.fix("repeat.sims", ImportPlan::ADD_ANYWAY)
    assert_includes import.plan.sims.map { |member| member.record.first_name }, "Odessa"
  end

  test "a home that isn't available leaves the household without one" do
    import = start("Households" => [ [ "Household name", "Lot", "Unit" ], [ "One", "Crick Cabana", nil ], [ "Two", "Crick Cabana", nil ],
                                     [ "Three", "Nowhere", nil ], [ "Four", "Crick Cabana", "Unit 1" ] ])

    assert_equal 3, import.plan.problems.size
    assert import.plan.problems.none?(&:fixable?)
    import.plan.save!
    assert_equal [ "One" ], @save.households.on_a_lot.pluck(:name)
    assert_equal 4, @save.households.count
  end

  test "an export brings everything back in a new save" do
    fill_the_first_save
    before = tabs_of(game_saves(:one))
    import = import_tabs(before)

    assert_equal %w[Households Sims Pets], import.tabs.map { |tab| tab["name"] }
    assert_empty import.column_problems
    assert_empty import.plan.problems.map(&:text)
    import.plan.save!

    after = tabs_of(@save)
    before.except("About this save").each { |name, rows| assert_equal comparable(rows), comparable(after[name]), name }
    assert_equal [ "spring", "Be kind", "Vatore household" ], @save.reload.then { |save| [ save.starting_season, save.notes, save.default_rental_owner.name ] }
    assert_equal 2, @user.mods.count
  end

  test "traits, skills and relationships come back from an export" do
    fill_the_first_save
    import_tabs(tabs_of(game_saves(:one))).plan.save!

    odessa = @save.sims.find_by!(first_name: "Odessa")
    mira = @save.sims.find_by!(first_name: "Mira")
    assert_equal [ "Bookworm", "Long Lived" ], odessa.traits.map(&:name)
    assert_equal [ [ "Gardening", 8 ], [ "Logic", 3 ] ], odessa.sim_skills.map { |row| [ row.skill.name, row.level ] }
    assert_equal [ "Child" ], Relationship.involving(odessa).map { |row| row.label_for(odessa) }
  end

  test "traits and skills can be typed on the Sims tab" do
    import = start("Sims" => [ [ "First name", "Age", "Traits", "Skill levels" ],
                               [ "Pip", "Child", "Bookworm, Clingy; Good; Evil; Sparkly", "Logic: 12; Charisma 4; Juggling 3; Painting" ] ])
    assert_equal [ "first_name", "age", "traits", "skills" ], import.tabs.first["columns"]

    problems = import.plan.problems.map(&:text)
    assert_includes problems, "Evil and Good can't be combined in the game. Evil will be left out."
    assert_includes problems, "Logic only goes to level 10, so it will be 10."
    assert(problems.any? { |text| text.include?("“Sparkly”") })
    assert(problems.any? { |text| text.include?("“Juggling 3”") })
    assert(problems.any? { |text| text.include?("“Painting”") })

    import.plan.save!
    pip = @save.sims.sole
    assert_equal [ traits(:bookworm), traits(:clingy_phase), traits(:good) ].map(&:id).sort, pip.trait_ids.sort # the childhood Clingy, for her age
    assert_equal [ [ "Logic", 10 ], [ "Charisma", 4 ] ], pip.sim_skills.map { |row| [ row.skill.name, row.level ] }
  end

  test "a Relationships tab connects Sims, with gendered labels too" do
    sheets = {
      "Sims" => [ [ "First name", "Last name", "Age", "Pronouns" ], [ "Cosima", "Hartwell", "Adult", "She / her" ], [ "Posy", "Vale", "Child", nil ] ],
      "Relationships" => [ [ "Sim", "Relationship", "Other Sim" ], [ "Cosima Hartwell", "Daughter", "Odessa Hartwell" ],
                           [ "Posy Vale", "Partner", "Cosima Hartwell" ], [ "Someone Unknown", "Friend", "Cosima Hartwell" ] ]
    }
    odessa = @save.sims.create!(first_name: "Odessa", last_name: "Hartwell", age: "elder", pronouns: "She / her")
    plan = start(sheets).plan

    assert(plan.problems.any? { |problem| problem.text.start_with?("Romance isn't available for children") })
    assert(plan.problems.any? { |problem| problem.text.include?("“Someone Unknown”") })
    assert_equal 1, plan.additions["relationship"]
    plan.save!

    cosima = @save.sims.find_by!(first_name: "Cosima")
    assert_equal [ "Daughter" ], Relationship.involving(odessa).map { |row| row.label_for(odessa) }
    assert_equal [ "Mother" ], Relationship.involving(cosima).map { |row| row.label_for(cosima) }
  end

  test "bringing an export back twice adds nothing the second time" do
    fill_the_first_save
    import_tabs(tabs_of(game_saves(:one))).plan.save!
    again = import_tabs(tabs_of(game_saves(:one))).plan

    assert_predicate again, :empty?
    assert_equal %w[Households Sims Pets Clubs Dynasties].sort, (again.problems.map(&:title) - [ "Small businesses" ]).sort
  end

  test "things with the same name go back to the right place" do
    twin = game_saves(:one).households.create!(name: "Willow Fen", funds: 1)
    sims(:mira).update!(household: twin)
    import_tabs(tabs_of(game_saves(:one))).plan.save!

    assert_equal 98_000, @save.sims.find_by!(first_name: "Odessa").household.funds
    assert_equal 1, @save.sims.find_by!(first_name: "Mira").household.funds
  end

  test "lots that were changed in this save stay as they are" do
    lot = @save.save_lots.find_by!(lot: lots(:crick_cabana))
    lot.update!(name: "My cabin")
    save_lots(:crick_cabana).update!(name: "The Nook", value: 5)
    import = import_tabs(tabs_of(game_saves(:one)))

    import.plan.save!
    assert_equal "My cabin", lot.reload.name

    import = import_tabs(tabs_of(game_saves(:one)))
    import.fix("repeat.lots", ImportPlan::REPLACE)
    import.plan.save!
    assert_equal [ "The Nook", 5 ], [ lot.reload.name, lot.value ]
  end

  test "tabs from an export can be left out, and anything that pointed to them says so" do
    fill_the_first_save
    import = import_tabs(tabs_of(game_saves(:one)))
    import.match({ "0" => "households", "1" => "", "2" => "pets" }, import.tabs.each_index.to_h { |index| [ index.to_s, import.tabs[index]["columns"].each_with_index.to_h { |field, column| [ column.to_s, field ] } ] }, [ "Clubs" ])

    assert_equal [ 0, 1, 0, 0 ], import.plan.additions.values_at("Sim", "club", "dynasty", "changed lot")
    assert(import.plan.problems.any? { |problem| problem.title == "Club leader" })
  end

  test "checks the columns before going on" do
    import = start("Sims" => [ %w[Age Mood], %w[Elder Happy] ])
    assert_match(/First name/, import.column_problems.sole)

    import.match({ "0" => "sims" }, { "0" => { "0" => "first_name", "1" => "first_name" } })
    assert_match(/only one column/, import.column_problems.sole)

    assert import.match({ "0" => "" }, {})
    assert_match(/at least one tab/, import.column_problems.sole)
  end

  test "keeps one unfinished import for each player, and refuses empty or huge ones" do
    start("Sims" => [ %w[Name], %w[Odessa] ])
    start("Sims" => [ %w[Name], %w[Mira] ])
    assert_equal 1, Import.where(user: @user).count

    assert_raises(SpreadsheetReader::Unreadable) { start("Sims" => [ %w[Name] ]) }
    assert_raises(SpreadsheetReader::Unreadable) { start("Sims" => [ %w[Name] ] * 5002) }
  end

  private

  # A rental with an owner, a tenant and an empty unit, plus a business, a club, two rival dynasties and some mods
  def fill_the_first_save
    save, lot, odessa, mira = game_saves(:one), save_lots(:crick_cabana), sims(:odessa), sims(:mira)
    lot.update!(name: "The Nook", lot_type: lot_types(:rental), build_status: "completed", value: 48_000, notes: "Two\nfloors", owner: households(:vatore))
    lot.units.create!(name: "Unit 2", value: 20_000, rent_per_day: 65, lease_days: 7, rating: 3, rules: [ "No Pets", "No Ghosts" ])
    households(:willow_fen).update!(home_choice: "unit-#{lot.units.create!(name: "Unit 1").id}")
    save.update!(default_rental_owner: households(:vatore), notes: "Be kind")
    odessa.small_businesses.create!(game_save: save, name: "Silver Thread", kind: "Tailor")

    club = clubs(:garden_society)
    club.requirements.create!(kind: "age", value: "Teen")
    club.requirements.create!(kind: "skill", value: "Gardening", level: 2)
    club.club_activities.create!(activity: activities(:garden))
    club.club_memberships.create!(sim: mira)
    club.update_columns(hangout_lot_id: lot.id)

    rival = save.dynasties.create!(name: "Marlowe Line", head_id: mira.id)
    DynastyRelationship.create!(dynasty: dynasties(:hartwell), other: rival, kind: "rival")
    mods(:cheat_menu).mod_attachments.create!(record: odessa)
    mods(:cheat_menu).mod_attachments.create!(record: lot)

    odessa.update!(trait_ids: [ traits(:bookworm).id, traits(:long_lived).id ])
    mira.update!(trait_ids: [ traits(:cheerful).id ])
    SimSkill.create!(sim: odessa, skill: skills(:gardening), level: 8)
    SimSkill.create!(sim: odessa, skill: skills(:logic), level: 3)
    Relationship.create!(sim: odessa, other_sim: mira, relationship_type: relationship_types(:child))
  end

  def tabs_of(save) = SaveExport.new(GameSave.find(save.id)).tabs

  def import_tabs(tabs)
    Import.start(@user, "backup.xlsx", tabs.transform_values { |rows| rows.each.with_index(1).map { |row, number| [ number, row.map { |cell| cell&.to_s } ] } })
  end

  # IDs are always new, and a pair of dynasties can be listed from either side
  def comparable(rows)
    id = rows.first.index("ID")
    rows.map { |row| id ? row.first(id) : row }.then { |all| rows.first.include?("Relationship") ? all.map { |row| row.compact.sort } : all }
  end

  def start(sheets)
    Import.start(@user, "tracker.xlsx", sheets.transform_values { |rows| rows.each.with_index(1).map { |cells, number| [ number, cells ] } })
  end
end
