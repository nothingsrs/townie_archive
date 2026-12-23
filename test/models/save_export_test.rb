require "test_helper"

class SaveExportTest < ActiveSupport::TestCase
  setup do
    @save = game_saves(:one)
    @odessa = sims(:odessa)
    @fen = households(:willow_fen)
    @vatore = households(:vatore)
    @lot = save_lots(:crick_cabana)
  end

  test "has a tab for everything, starting with the import template's columns" do
    tabs = SaveExport.new(@save).tabs

    assert_equal [ "About this save", "Households", "Sims", "Pets", "Lots", "Units", "Small businesses", "Clubs", "Club members",
                   "Dynasties", "Dynasty members", "Dynasty relationships", "Mods & CC" ], tabs.keys
    assert_equal [ "Household name", "World", "Lot", "Unit", "Funds", "Generation", "Roommates", "EA family", "Gallery link", "Notes" ],
                 tabs["Households"].first.first(10)
    assert_equal [ "First name", "Last name", "Pronouns", "Relationship status", "Age", "Life state", "Career", "Aspiration", "Household", "Notes" ],
                 tabs["Sims"].first.first(10)
    assert_equal [ "Pet name", "Species", "Household", "Breed" ], tabs["Pets"].first
    tabs.each { |name, rows| assert_equal [ rows.first.size ], rows.map(&:size).uniq, name }
  end

  test "households, Sims, pets, lots and units" do
    @lot.update!(name: "The Nook", lot_type: lot_types(:rental), build_status: "completed", value: 48_000, owner: @vatore)
    @lot.units.create!(name: "Unit 2")
    @fen.update!(home_choice: "unit-#{@lot.units.create!(name: "Unit 1").id}")
    @odessa.small_businesses.create!(game_save: @save, name: "Silver Thread", kind: "Tailor")

    fen = row("Households", "Household name" => "Willow Fen")
    assert_equal [ "Willow Creek", "Crick Cabana", "Unit 1", 98_000, 2, "No" ],
                 fen.values_at("World", "Lot", "Unit", "Funds", "Generation", "EA family")

    odessa = row("Sims", "First name" => "Odessa")
    assert_equal [ "Partnered", "Elder", "Spellcaster", "Education", "Renaissance Sim", "Willow Fen" ],
                 odessa.values_at("Relationship status", "Age", "Life state", "Career", "Aspiration", "Household")
    assert_equal [ "No career", nil ], row("Sims", "First name" => "Mira").values_at("Career", "Household")

    assert_equal [ "Dog", "Willow Fen" ], row("Pets", "Pet name" => "Clover").values_at("Species", "Household")
    assert_equal [ "The Nook", "Residential Rental", "Completed", 48_000, "Vatore household" ],
                 row("Lots", "Lot" => "Crick Cabana").values_at("Your name for it", "Lot type", "Build status", "Value", "Owner")
    assert_equal "Willow Fen", row("Units", "Unit" => "Unit 1")["Household"]
    assert_nil row("Units", "Unit" => "Unit 2")["Household"]
    assert_equal [ "Odessa Hartwell", "Home" ], row("Small businesses", "Business name" => "Silver Thread").values_at("Owner", "Runs from")
  end

  test "clubs, dynasties and mods" do
    clubs(:garden_society).requirements.create!(kind: "skill", value: "Gardening", level: 2)
    rival = @save.dynasties.create!(name: "Marlowe Line", head_id: sims(:mira).id)
    DynastyRelationship.create!(dynasty: rival, other: dynasties(:hartwell), kind: "rival")
    mods(:cheat_menu).mod_attachments.create!(record: @lot)

    assert_equal [ "Odessa Hartwell", "Open to join", "Skill: Gardening level 2" ],
                 row("Clubs", "Club name" => "Garden Society").values_at("Leader", "Joining", "Requirements")
    assert_equal "Odessa Hartwell", row("Club members", "Club" => "Garden Society")["Sim"]
    assert_equal [ 2, 6, 8, "Caring" ],
                 row("Dynasties", "Dynasty name" => "Hartwell Legacy").values_at("Generation", "Prestige", "Unity", "Ideals")
    assert_equal "Head", row("Dynasty members", "Sim" => "Odessa Hartwell")["Role"]
    assert_equal "Rival", rows("Dynasty relationships").sole["Relationship"]
    assert_equal [ "Yes", "No", "Lot: Crick Cabana, Willow Creek" ],
                 row("Mods & CC", "Name" => "Overhauled Cheat Menu").values_at("Installed", "Required in this save", "Used by")
    assert_equal "Yes", row("Mods & CC", "Name" => "Cottage Clutter Pack")["Required in this save"]
    assert_equal 2, rows("Mods & CC").size
  end

  test "things with the same name can be told apart" do
    twin = @save.households.create!(name: "Willow fen")

    assert_equal "Willow Fen ##{@fen.id}", row("Sims", "First name" => "Odessa")["Household"]
    assert_equal twin.id, row("Households", "Household name" => "Willow fen")["ID"]
  end

  test "writes a real spreadsheet, and never runs a name as a formula" do
    sims(:mira).update!(first_name: "=1+1", last_name: "007")
    files = {}
    zip = Zip::File.open_buffer(StringIO.new(SaveExport.new(@save).to_xlsx))
    zip.each { |entry| files[entry.name] = entry.get_input_stream.read.force_encoding("UTF-8") }

    assert_equal 13, files.keys.grep(%r{worksheets/sheet\d+\.xml\z}).size
    assert_match "Mods &amp; CC", files["xl/workbook.xml"]
    assert files.values.any? { |xml| xml.include?("=1+1") }
    assert files.values.none? { |xml| xml.include?("<f>") }
    assert files.values.any? { |xml| xml.include?("007") }
  end

  test "the file is named after the save" do
    assert_equal "townie-archive-oakmere-legacy.xlsx", SaveExport.new(@save).filename
    assert_equal "townie-archive-save.xlsx", SaveExport.new(GameSave.new(name: "私のセーブ")).filename
  end

  private

  # A tab's rows as { heading => value }
  def rows(tab)
    headings, *rows = SaveExport.new(@save.reload).tabs.fetch(tab)
    rows.map { |row| headings.zip(row).to_h }
  end

  def row(tab, match)
    rows(tab).find { |row| match <= row } || flunk("No row for #{match} on the #{tab} tab")
  end
end
