require "test_helper"

class LocalTimeTest < ActionDispatch::IntegrationTest
  setup do
    # 11:30 at night on December 25 in Vancouver, which stays at UTC-7 all year
    users(:one).guestbook_notes.create!(name: "Moss", message: "Hello!", color: "yellow", status: "showing", created_at: Time.utc(2026, 12, 26, 6, 30))
  end

  test "dates are in the visitor's own time zone" do
    { "America/Vancouver" => "Dec 25, 2026", "Europe/Paris" => "Dec 26, 2026", "Not/AZone" => "Dec 25, 2026" }.each do |zone, date|
      cookies[:time_zone] = zone
      get guestbook_notes_url
      assert_select ".guestbook-note time", date
    end
    assert_equal "UTC", Time.zone.name
  end
end
