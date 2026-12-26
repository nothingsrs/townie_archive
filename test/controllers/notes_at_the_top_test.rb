require "test_helper"

class NotesAtTheTopTest < ActionDispatch::IntegrationTest
  setup { sign_in_as users(:one) }

  test "notes are beside the picture once there are some, and at the bottom until then" do
    [ sims(:odessa), households(:willow_fen), save_lots(:crick_cabana), mods(:clutter) ].each do |record|
      record.update_columns(notes: nil)
      get polymorphic_url(record)
      assert_select ".about-paper", 0
      assert_select ".record-notes a", "Write a note"

      record.update_columns(notes: "Remember the cake")
      get polymorphic_url(record)
      assert_select ".record-heading .about-paper .notes", "Remember the cake"
      assert_select ".record-notes", 0
    end
  end
end
