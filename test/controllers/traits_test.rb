require "test_helper"

class TraitsTest < ActionDispatch::IntegrationTest
  MODAL = { "Turbo-Frame" => "modal" }.freeze

  setup do
    sign_in_as users(:one)
    @odessa = sims(:odessa) # an elder
  end

  test "Personality/CAS traits count against the game's limit for the age; earned ones don't" do
    @odessa.update!(trait_ids: [ traits(:bookworm), traits(:cheerful), traits(:good), traits(:long_lived) ].map(&:id))
    assert_equal 3, @odessa.cas_traits.size
    assert_empty @odessa.trait_warnings

    @odessa.update!(trait_ids: @odessa.trait_ids + [ traits(:loner).id ])
    assert_match "has 4 Personality/CAS traits, and the game allows 3 for elders", @odessa.trait_warnings.first

    mira = sims(:mira) # a teen
    mira.update!(trait_ids: [ traits(:wise).id ])
    assert_equal [ "Wise isn't available to teens in the game." ], mira.trait_warnings
  end

  test "names can repeat across kinds" do
    assert_not_equal traits(:clingy_toddler), traits(:clingy_phase)
    assert_not Trait.new(name: "Clingy", kind: "toddler", pack: "Base Game").valid?
  end

  test "the card shows both groups, and Change traits saves only traits" do
    @odessa.update!(trait_ids: [ traits(:bookworm).id, traits(:long_lived).id ])
    get sim_url(@odessa)
    assert_select ".traits-paper h2", "Traits"
    assert_select ".traits-paper h3", "Personality/CAS"
    assert_select ".traits-paper h3", "Reward and other traits"
    assert_select ".traits-paper p", "Bookworm (1 of 3)"
    assert_select ".traits-paper h3 + p", "Long Lived"

    get edit_sim_section_url(@odessa, "traits"), headers: MODAL
    assert_select "dialog [role=tab]", 2
    assert_select "dialog .dialog-footer input[type=submit]", 1 # stays in view while the list scrolls
    assert_select "dialog input[name='sim[trait_ids][]'][value='#{traits(:wise).id}']"

    patch sim_section_url(@odessa, "traits"), params: { sim: { trait_ids: [ "", traits(:wise).id ], first_name: "Changed" } }
    assert_redirected_to sim_url(@odessa)
    assert_equal [ "Wise" ], @odessa.reload.traits.map(&:name)
    assert_equal "Odessa", @odessa.first_name

    patch sim_section_url(@odessa, "traits"), params: { sim: { trait_ids: [ "" ] } }
    assert_empty @odessa.reload.traits
    get sim_url(@odessa)
    assert_select ".traits-paper a", "Choose traits"
  end

  test "too many traits gets a reminder that can be dismissed, not a block" do
    @odessa.update!(trait_ids: [ traits(:bookworm), traits(:cheerful), traits(:good), traits(:loner) ].map(&:id))
    get sim_url(@odessa)
    assert_select ".size-warning", /4 Personality\/CAS traits/
  end

  test "a new Sim can get traits as they're added" do
    post sims_url, params: { sim: { first_name: "Pip", age: "teen", trait_ids: [ "", traits(:bookworm).id ] } }
    assert_equal [ "Bookworm" ], Sim.find_by!(first_name: "Pip").traits.map(&:name)
  end

  test "a club's trait requirement can now be checked" do
    requirement = clubs(:garden_society).requirements.build(choice: "trait:Bookworm")
    assert_equal false, requirement.met_by?(@odessa)
    @odessa.update!(trait_ids: [ traits(:bookworm).id ])
    assert_equal true, requirement.met_by?(@odessa.reload)
  end

  test "Personality/CAS traits that conflict can't be combined, as in the game" do
    patch sim_section_url(@odessa, "traits"), headers: MODAL, params: { sim: { trait_ids: [ "", traits(:good).id, traits(:evil).id ] } }
    assert_response :unprocessable_content
    assert_select "dialog .form-errors", /Evil and Good can't be combined/
    assert_empty @odessa.reload.traits

    get edit_sim_section_url(@odessa, "traits"), headers: MODAL
    assert_select "[data-name='Good'][data-clashes='Evil,Mean']"

    assert_no_difference("Sim.count") do
      post sims_url, params: { sim: { first_name: "Pip", age: "teen", trait_ids: [ traits(:good).id, traits(:evil).id ] } }
    end
  end
end
