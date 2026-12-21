require "test_helper"

class ImportsControllerTest < ActionDispatch::IntegrationTest
  MODAL = { "Turbo-Frame" => "modal" }.freeze

  setup do
    @user = users(:one)
    @save = game_saves(:one)
    sign_in_as @user
  end

  test "pastes, matches, fixes and imports" do
    get new_import_url, headers: MODAL
    assert_select "input[type=file]"
    get paste_import_url, headers: MODAL
    assert_select "textarea[name=cells]"

    post import_url, params: { kind: "sims", cells: "Name\tAge\nWinona Fen\tOld" }, headers: MODAL
    assert_redirected_to edit_import_url
    get edit_import_url, headers: MODAL
    assert_select "option[selected]", "First and last name"

    patch import_url, params: { kinds: { "0" => "sims" }, columns: { "0" => { "0" => "full_name", "1" => "age" } } }, headers: MODAL
    assert_redirected_to import_url
    get import_url, headers: MODAL
    assert_select ".import-problems select option", "Elder"

    patch fix_import_url, params: { key: "value.Age.old", value: "Elder" }, headers: MODAL
    get import_url, headers: MODAL
    assert_select ".import-problems", 0
    assert_select ".fixes-made"

    assert_difference("@save.sims.count", 1) { post finish_import_url }
    assert_redirected_to sims_url
    assert_equal "1 Sim imported.", flash[:notice]
    assert_equal "elder", @save.sims.find_by!(first_name: "Winona").age
    assert_not Import.exists?
  end

  test "uploads a file" do
    Tempfile.create([ "sims", ".csv" ]) do |file|
      file.write("First name,Last name\nWinona,Fen")
      file.rewind
      post import_url, params: { file: Rack::Test::UploadedFile.new(file.path, "text/csv") }, headers: MODAL
    end

    assert_redirected_to edit_import_url
    assert_match(/\Asims.*\.csv\z/, Import.find_by!(user: @user).source)
  end

  test "a downloaded export can be uploaded into another save" do
    get game_save_export_url(@save)
    backup = response.body
    other = @user.game_saves.create!(name: "Second save")
    @user.update!(current_game_save: other)

    Tempfile.create([ "backup", ".xlsx" ], binmode: true) do |file|
      file.write(backup)
      file.rewind
      post import_url, params: { file: Rack::Test::UploadedFile.new(file.path, XlsxFile::TYPE, true) }, headers: MODAL
    end
    get edit_import_url, headers: MODAL
    assert_select ".backup-tabs input[checked]", Import.sole.backup.size

    tabs = Import.sole.tabs.each_with_index.to_h { |tab, index| [ index.to_s, tab ] }
    columns = tabs.transform_values { |tab| tab["columns"].each_with_index.to_h { |field, column| [ column.to_s, field.to_s ] } }
    patch import_url, params: { kinds: tabs.transform_values { |tab| tab["kind"] }, columns: columns, backup: [ "Clubs", "Club members" ] }, headers: MODAL
    get import_url, headers: MODAL
    assert_select "p", /1 club/
    post finish_import_url

    assert_equal [ "Odessa" ], other.clubs.sole.sims.map(&:first_name)
    assert_empty other.dynasties
  end

  test "says what's wrong, and keeps what was pasted" do
    post import_url, headers: MODAL
    assert_response :unprocessable_content
    assert_select ".form-errors", /Choose a file/

    post import_url, params: { kind: "pets", cells: "Pet name" }, headers: MODAL
    assert_response :unprocessable_content
    assert_select "textarea", /Pet name/

    post import_url, params: { kind: "pets", cells: "Pet name\nClover" }, headers: MODAL
    patch import_url, params: { kinds: { "0" => "pets" }, columns: { "0" => { "0" => "name" } } }, headers: MODAL
    assert_response :unprocessable_content
    assert_select ".form-errors li", 2
  end

  test "starts again when there's nothing to continue, and stays out of other players' imports" do
    Import.start(users(:two), "Theirs", { "Sims" => [ [ 1, [ "Name" ] ], [ 2, [ "Someone" ] ] ] })

    get import_url, headers: MODAL
    assert_redirected_to new_import_url
    post finish_import_url
    assert_redirected_to new_import_url
  end
end
