require "test_helper"

class ModAttachmentTest < ActiveSupport::TestCase
  setup do
    @save = game_saves(:one)
    @cheats = mods(:cheat_menu)
    @clutter = mods(:clutter)
    @odessa = sims(:odessa)
    @lot = save_lots(:crick_cabana)
  end

  test "attaches to a Sim, a household or a lot, once each" do
    [ @odessa, households(:willow_fen), @lot ].each do |record|
      attachment = @cheats.mod_attachments.create!(record: record)
      assert_equal record, attachment.reload.record
      assert_equal record, ModAttachment.find_record(@save, ModAttachment.key_for(record))
      assert_not @cheats.mod_attachments.new(record: record).valid?
      assert_equal [ attachment ], ModAttachment.of(record).to_a
    end
  end

  test "needs exactly one record, from the same player" do
    assert_not @cheats.mod_attachments.new.valid?
    assert_not @cheats.mod_attachments.new(sim: @odessa, save_lot: @lot).valid?
    assert_not @cheats.mod_attachments.new(record: sims(:other_player)).valid?
  end

  test "records from other saves cannot be found" do
    [ ModAttachment.key_for(sims(:other_player)), "dynasty-1", "", nil ].each do |key|
      assert_raises(ActiveRecord::RecordNotFound) { ModAttachment.find_record(@save, key) }
    end
  end

  test "filters by what uses an entry in the open save" do
    second = users(:one).game_saves.create!(name: "Second save")
    @clutter.mod_attachments.create!(record: @lot)
    library = users(:one).mods

    assert_equal [ @clutter ], library.matching({ used_by: "lot" }, @save).to_a
    assert_empty library.matching({ used_by: "lot" }, second)
    assert_empty library.matching({ used_by: "sim" }, @save)
    assert_equal [ @cheats ], library.matching({ used_by: "general" }, @save).to_a
  end

  test "goes with its record or its entry, and leaves the other one" do
    @cheats.mod_attachments.create!(record: @odessa)
    assert_no_difference("Mod.count") { @odessa.destroy! }
    assert_empty @cheats.mod_attachments.reload

    @cheats.mod_attachments.create!(record: @lot)
    @cheats.destroy!
    assert_empty ModAttachment.of(@lot)
  end

  test "deleting a save deletes its attachments and keeps the library" do
    @cheats.mod_attachments.create!(record: @lot)
    @cheats.mod_attachments.create!(record: @odessa)
    assert_difference("ModAttachment.count", -2) do
      assert_no_difference("Mod.count") { @save.destroy! }
    end
  end
end
