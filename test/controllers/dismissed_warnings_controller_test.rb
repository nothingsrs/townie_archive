require "test_helper"

class DismissedWarningsControllerTest < ActionDispatch::IntegrationTest
  setup do
    sign_in_as users(:one)
    @fen = households(:willow_fen)
    8.times { |number| @fen.sims.create!(game_save: game_saves(:one), first_name: "Sim #{number}") }
  end

  test "a dismissed warning stays hidden until something changes" do
    get household_url(@fen)
    assert_select ".size-warning", /Willow Fen has 10 members/
    dismiss
    assert_redirected_to household_url(@fen)

    [ household_url(@fen), sim_url(@fen.sims.last) ].each do |page|
      get page
      assert_select ".size-warning", 0
    end

    @fen.sims.create!(game_save: game_saves(:one), first_name: "One more")
    get household_url(@fen)
    assert_select ".size-warning", /11 members/
    dismiss
    assert_equal 1, DismissedWarning.count
  end

  test "dismissed warnings can be brought back from Settings" do
    get account_url
    assert_select ".dismissed-warnings", 0
    get household_url(@fen)
    dismiss

    get account_url
    assert_select ".dismissed-warnings", /1 warning/
    delete dismissed_warnings_url
    assert_redirected_to account_url
    get household_url(@fen)
    assert_select ".size-warning", 1
  end

  test "installing a mod, then removing it, warns again" do
    clutter = mods(:clutter)
    get mod_url(clutter)
    dismiss
    get mod_url(clutter)
    assert_select ".size-warning", 0

    clutter.update!(installed: true)
    clutter.update!(installed: false)
    get mod_url(clutter)
    assert_select ".size-warning", 1
  end

  test "dismissing only affects your own account" do
    get household_url(@fen)
    dismiss
    assert_equal [ users(:one) ], DismissedWarning.all.map(&:user)

    sign_in_as users(:two)
    delete dismissed_warnings_url
    assert_equal 1, DismissedWarning.count
  end

  private

  # Presses the Dismiss button on the page that's open
  def dismiss
    values = css_select(".dismissible input[type=hidden]").to_h { |input| [ input["name"], input["value"] ] }
    post dismissed_warnings_url, params: values.slice("key", "situation"), headers: { "Referer" => request.url }
  end
end
