require "test_helper"

class ClubTest < ActiveSupport::TestCase
  setup do
    @club = clubs(:garden_society)
    @mira = sims(:mira)
  end

  test "a club can start without a leader" do
    assert game_saves(:one).clubs.create(name: "Pixel Pals").persisted?
  end

  test "choosing a leader makes them a member, once" do
    @club.update!(leader: @mira)
    @club.update!(name: "Renamed")
    assert_equal [ @mira, sims(:odessa) ], @club.sims.by_name.to_a
  end

  test "Sims from another save cannot lead or join" do
    assert_not @club.update(leader: sims(:other_player))
    assert_not @club.club_memberships.new(sim: sims(:other_player)).valid?
  end

  test "a Sim joins a club only once" do
    assert_not @club.club_memberships.new(sim: sims(:odessa)).valid?
  end

  test "deleting the leader keeps the club" do
    sims(:odessa).destroy!
    assert_nil @club.reload.leader
    assert_empty @club.club_memberships
  end

  test "filters and sorts" do
    big = game_saves(:one).clubs.create!(name: "Big Club", joining: "invite")
    5.times { |n| big.sims << game_saves(:one).sims.create!(first_name: "Sim #{n}") }
    all = game_saves(:one).clubs

    assert_equal [ big ], all.matching(size: "medium")
    assert_equal [ @club ], all.matching(size: "small", joining: "open", q: "garden")
    assert_equal [ big, @club ], all.sorted("largest").to_a
    assert_equal [ @club, big ], all.sorted("name_desc").to_a
  end

  test "more than eight members is allowed, with a warning" do
    8.times { |n| @club.sims << game_saves(:one).sims.create!(first_name: "Sim #{n}") }
    assert @club.reload.over_game_limit?
    assert @club.valid?
  end

  test "deleting a save deletes its clubs" do
    assert_difference("Club.count", -1) { game_saves(:one).destroy! }
  end
end
