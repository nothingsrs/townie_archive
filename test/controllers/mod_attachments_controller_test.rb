require "test_helper"

class ModAttachmentsControllerTest < ActionDispatch::IntegrationTest
  MODAL = { "Turbo-Frame" => "modal" }.freeze

  setup do
    sign_in_as users(:one)
    @clutter = mods(:clutter)
    @odessa = sims(:odessa)
    @lot = save_lots(:crick_cabana)
  end

  test "attaches from the entry's page, and shows up on both sides" do
    get mod_url(@clutter)
    assert_select ".empty-state strong", "Applies to your whole game"

    get new_mod_attachment_url(@clutter, kind: "lot"), headers: MODAL
    assert_select "label strong", "Crick Cabana"
    post mod_attachments_url(@clutter), params: { kind: "lot", record_ids: [ @lot.id ] }
    assert_redirected_to mod_url(@clutter)

    get mod_url(@clutter)
    assert_select ".row-list a", "Crick Cabana"
    get save_lot_url(@lot)
    assert_select ".row-list a", "Cottage Clutter Pack"
    get mods_url
    assert_select "td a", "Crick Cabana"
    get mods_url, params: { used_by: "general" }
    assert_select "tbody th", 1

    get new_mod_attachment_url(@clutter, kind: "lot"), headers: MODAL
    assert_select "label strong", text: "Crick Cabana", count: 0
  end

  test "opens every kind of list" do
    [ "sim", "household", "lot", "nonsense", nil ].each do |kind|
      get new_mod_attachment_url(@clutter, kind: kind), headers: MODAL
      assert_response :success
    end
  end

  test "attaches from a Sim's, household's and lot's page" do
    [ @odessa, households(:willow_fen), @lot ].each do |record|
      key = ModAttachment.key_for(record)
      get polymorphic_url(record)
      assert_select ".empty-state strong", "No mods or CC attached"

      get new_record_mod_url(record: key), headers: MODAL
      assert_select "input[type=checkbox]", 2
      post record_mods_url, params: { record: key, mod_ids: [ @clutter.id, mods(:other_player).id ] }
      assert_redirected_to polymorphic_url(record)
      assert_equal [ @clutter ], ModAttachment.of(record).map(&:mod)
    end

    get mods_url
    assert_select "td a", "Crick Cabana +2"
  end

  test "adds something new and attaches it in one go" do
    get new_mod_url(attach_to: "sim-#{@odessa.id}"), headers: MODAL
    assert_select "input[name=attach_to][value='sim-#{@odessa.id}']"

    post mods_url, params: { attach_to: "sim-#{@odessa.id}", mod: { name: "Silver Bun Hair", kind: "cc", category: "CAS" } }
    assert_redirected_to sim_url(@odessa)
    assert_equal [ "Silver Bun Hair" ], ModAttachment.of(@odessa).map { |attachment| attachment.mod.name }
  end

  test "detaches, then goes back to where it was clicked" do
    { "record" => sim_url(@odessa), nil => mod_url(@clutter) }.each do |from, destination|
      attachment = @clutter.mod_attachments.create!(record: @odessa)
      delete mod_attachment_url(@clutter, attachment, from: from)
      assert_redirected_to destination
      assert_empty ModAttachment.of(@odessa)
    end
  end

  test "points out attachments in other saves" do
    second = users(:one).game_saves.create!(name: "Second save")
    @clutter.mod_attachments.create!(record: second.sims.create!(first_name: "Pip"))

    get mod_url(@clutter)
    assert_select ".empty-state strong", "Not used in #{game_saves(:one).name}"
    assert_select ".dialog-hint", "Also attached to 1 record in your other saves."
    get mods_url
    assert_select "td span", "Not in this save"
  end

  test "cannot use another player's entries or records" do
    other = mods(:other_player)
    post mod_attachments_url(other), params: { kind: "sim", record_ids: [ @odessa.id ] }
    assert_response :not_found
    post record_mods_url, params: { record: "sim-#{sims(:other_player).id}", mod_ids: [ @clutter.id ] }
    assert_response :not_found
    post mod_attachments_url(@clutter), params: { kind: "sim", record_ids: [ sims(:other_player).id ] }
    assert_empty ModAttachment.all
  end

  test "lots that can't be edited can't have mods or CC" do
    get new_mod_attachment_url(@clutter, kind: "lot"), headers: MODAL
    assert_select "label strong", text: "Movie Studio", count: 0

    get new_record_mod_url(record: "lot-#{save_lots(:studio).id}"), headers: MODAL
    assert_response :not_found
  end
end
