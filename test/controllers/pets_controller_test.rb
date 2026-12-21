require "test_helper"

class PetsControllerTest < ActionDispatch::IntegrationTest
  MODAL = { "Turbo-Frame" => "modal" }.freeze

  setup do
    sign_in_as users(:one)
    @household = households(:willow_fen)
    @pet = pets(:clover)
  end

  test "adds a pet" do
    get new_household_pet_url(@household), headers: MODAL
    assert_response :success

    post household_pets_url(@household), params: { pet: { name: "Mochi", species: "cat", breed: "Tabby" } }
    assert_redirected_to household_url(@household)
    assert_equal %w[Clover Mochi], @household.pets.pluck(:name)
  end

  test "keeps the pop-up open when the name is missing" do
    post household_pets_url(@household), headers: MODAL, params: { pet: { name: "", species: "cat" } }
    assert_response :unprocessable_content
    assert_select "dialog .form-errors"
  end

  test "edits a pet" do
    get edit_pet_url(@pet), headers: MODAL
    assert_response :success

    patch pet_url(@pet), params: { pet: { species: "horse" } }
    assert @pet.reload.horse?
  end

  test "removes a pet" do
    assert_difference("Pet.count", -1) { delete pet_url(@pet) }
  end

  test "cannot add a pet to another player's household" do
    post household_pets_url(households(:other_player)), params: { pet: { name: "Mochi", species: "cat" } }
    assert_response :not_found
  end

  test "cannot change another player's pet" do
    pet = households(:other_player).pets.create!(name: "Rex", species: "dog")
    patch pet_url(pet), params: { pet: { name: "Mine" } }
    assert_response :not_found
  end
end
