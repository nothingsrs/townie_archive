require "test_helper"

class PhotosTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper

  MODAL = { "Turbo-Frame" => "modal" }.freeze
  UPLOADS = "/rails/active_storage/direct_uploads"

  setup do
    sign_in_as users(:one)
    @odessa = sims(:odessa)
  end

  test "every kind of page has a button for its first photo" do
    [ @odessa, households(:willow_fen), save_lots(:crick_cabana), clubs(:garden_society), dynasties(:hartwell) ].each do |record|
      get polymorphic_url(record)
      assert_select ".record-photo figcaption a[data-turbo-frame=modal]", text: "Add a photo"
    end
  end

  test "adds a photo with words on it" do
    get edit_photo_url(kind: "sim", record_id: @odessa.id), headers: MODAL
    assert_select "dialog h2", "Add a photo of Odessa Hartwell"
    assert_select ".dialog-remove", 0

    patch photo_url(kind: "sim", record_id: @odessa.id), params: { photo: { image: signed, small: signed, caption: " in the  garden " } }
    assert_redirected_to sim_url(@odessa)
    assert_equal [ "in the garden", @odessa.game_save ], [ @odessa.reload.photo.caption, @odessa.photo.game_save ]

    get sim_url(@odessa)
    assert_select ".record-picture img.photo-picture[alt='Photo of Odessa Hartwell']"
    assert_select ".record-photo figcaption", text: "in the garden"

    get sims_url
    assert_select ".mini-photo img.photo-picture", 1
  end

  test "pets and lots that can't be edited can have photos too" do
    patch photo_url(kind: "pet", record_id: pets(:clover).id), params: { photo: { image: signed, small: signed, caption: "" } }
    assert_redirected_to household_url(households(:willow_fen))
    assert_nil pets(:clover).reload.photo.caption

    studio = save_lots(:studio)
    patch photo_url(kind: "lot", record_id: studio.id), params: { photo: { image: signed, small: signed, caption: "" } }
    assert studio.reload.photo
    get save_lot_url(studio)
    assert_select ".record-actions a", text: "Change photo"
  end

  test "changes only the words, and keeps the picture" do
    photo = add_photo(@odessa)
    picture = photo.image.blob

    patch photo_url(kind: "sim", record_id: @odessa.id), params: { photo: { image: "", small: "", caption: "older and wiser" } }
    assert_equal [ "older and wiser", picture ], [ photo.reload.caption, photo.image.blob ]
  end

  test "a new picture takes the place of the old one, which is deleted" do
    photo = add_photo(@odessa)

    assert_enqueued_jobs 2, only: ActiveStorage::PurgeJob do
      patch photo_url(kind: "sim", record_id: @odessa.id), params: { photo: { image: signed, small: signed, caption: "" } }
    end
    assert_equal [ photo ], Photo.where(record: @odessa).to_a
  end

  test "says what's wrong, and keeps the words" do
    problems = {
      { image: "", small: "", caption: "hello" } => "Choose a photo first",
      { image: signed("picture.png"), small: signed, caption: "hello" } => "That file isn't a photo we can use. Try a JPG or PNG.",
      { image: "made-up", small: "made-up", caption: "hello" } => "The photo didn't finish uploading. Choose it again."
    }

    problems.each do |photo, problem|
      patch photo_url(kind: "sim", record_id: @odessa.id), headers: MODAL, params: { photo: photo }
      assert_response :unprocessable_content
      assert_select "dialog .form-errors li", text: problem
      assert_select "input[name='photo[caption]'][value=hello]"
    end
    assert_nil @odessa.reload.photo
  end

  test "removes a photo, and its files" do
    add_photo(@odessa)
    get edit_photo_url(kind: "sim", record_id: @odessa.id), headers: MODAL
    assert_select ".dialog-remove button", "Remove photo"

    assert_enqueued_jobs 2, only: ActiveStorage::PurgeJob do
      delete photo_url(kind: "sim", record_id: @odessa.id)
    end
    assert_redirected_to sim_url(@odessa)
    assert_nil @odessa.reload.photo
  end

  test "photos go when their record, household or save does" do
    add_photo(@odessa)
    assert_difference("Photo.count", -1) { delete sim_url(@odessa) }

    add_photo(pets(:clover))
    assert_difference("Photo.count", -1) { delete household_url(households(:willow_fen)) }

    add_photo(save_lots(:crick_cabana))
    assert_difference("Photo.count", -1) { game_saves(:one).destroy! }
  end

  test "chooses which part shows" do
    photo = add_photo(@odessa)
    get sim_url(@odessa)
    assert_select ".record-picture img[style]", 0

    patch photo_url(kind: "sim", record_id: @odessa.id), params: { photo: { image: "", small: "", caption: "", focus_x: "20", focus_y: "50" } }
    assert_equal [ 20, 50 ], [ photo.reload.focus_x, photo.focus_y ]
    get sim_url(@odessa)
    assert_select ".record-picture img[style='object-position: 20% 50%']", 1

    patch photo_url(kind: "sim", record_id: @odessa.id), headers: MODAL, params: { photo: { caption: "", focus_x: "400" } }
    assert_response :unprocessable_content
  end

  test "deleting an account deletes its photo files" do
    files = [ @odessa, save_lots(:crick_cabana), pets(:clover) ].flat_map { |record| add_photo(record).then { |photo| [ photo.image.blob, photo.small.blob ] } }
    assert files.all? { |file| stored?(file) }

    perform_enqueued_jobs { delete account_url, params: { confirmation: "DELETE" } }
    assert_equal 0, Photo.count
    assert files.none? { |file| stored?(file) }
    assert_empty ActiveStorage::Blob.all
  end

  test "lists a save's photos for the download" do
    get account_url
    assert_select ".photo-download", 0

    add_photo(@odessa)
    add_photo(Sim.create!(game_save: @odessa.game_save, first_name: "Odessa", last_name: "Hartwell"))
    add_photo(Sim.create!(game_save: @odessa.game_save, first_name: "A/B: C"))
    get account_url
    assert_select ".photo-download[data-photo-zip-list-value='#{game_save_photos_path(@odessa.game_save)}'] button", "Download photos (.zip)"

    get game_save_photos_url(@odessa.game_save)
    assert_equal [ "Sims/Odessa Hartwell.jpg", "Sims/Odessa Hartwell (2).jpg", "Sims/A-B- C.jpg" ], response.parsed_body.map { |photo| photo["name"] }
    assert response.parsed_body.all? { |photo| photo["url"].start_with?("http") }

    get game_save_photos_url(game_saves(:two))
    assert_response :not_found
  end

  test "the weekly check deletes only old files that nothing uses" do
    kept = add_photo(@odessa).image.blob.key
    storage = FakeStorage.new([ [ kept, 9.days.ago ], [ "forgotten", 9.days.ago ], [ "just-uploaded", 1.minute.ago ] ])
    LeftoverPhotosJob.perform_now(storage)
    assert_equal [ "forgotten" ], storage.deleted

    wrong = FakeStorage.new(Array.new(30) { |number| [ "file-#{number}", 9.days.ago ] })
    assert_raises(RuntimeError) { LeftoverPhotosJob.perform_now(wrong) }
    assert_empty wrong.deleted
  end

  test "resetting a lot removes its photo" do
    lot = save_lots(:crick_cabana)
    add_photo(lot)
    patch reset_save_lot_url(lot), headers: MODAL
    assert_nil lot.reload.photo
  end

  test "a copied save shares the files, and they stay until both are gone" do
    photo = add_photo(@odessa)
    copy = SaveCopy.new(game_saves(:one)).tap(&:save).game_save
    copied = copy.sims.find_by!(first_name: "Odessa").photo
    assert_equal [ photo.caption, photo.image.blob ], [ copied.caption, copied.image.blob ]

    perform_enqueued_jobs { photo.destroy! }
    assert copied.reload.image.blob.service.exist?(copied.image.blob.key)

    perform_enqueued_jobs { copied.destroy! }
    assert_empty ActiveStorage::Blob.all
  end

  test "cannot see, change or remove another player's photo" do
    theirs = sims(:other_player)
    add_photo(theirs)
    address = { kind: "sim", record_id: theirs.id }

    get edit_photo_url(address), headers: MODAL
    assert_response :not_found
    patch photo_url(address), params: { photo: { image: signed, small: signed, caption: "" } }
    assert_response :not_found
    delete photo_url(address)
    assert_response :not_found
    assert theirs.reload.photo
  end

  test "only things that can have a photo have a photo address" do
    get edit_photo_url(kind: "user", record_id: users(:one).id), headers: MODAL
    assert_response :not_found
  end

  test "gives signed-in players an address to upload to" do
    post UPLOADS, params: { blob: upload_details }, as: :json
    assert_response :success
    assert response.parsed_body["signed_id"].present?
    assert response.parsed_body.dig("direct_upload", "url").present?
  end

  test "refuses uploads that are signed out, too big or not a photo" do
    [ { byte_size: Photo::MAX_SIZE + 1 }, { byte_size: 0 }, { content_type: "text/html" } ].each do |change|
      post UPLOADS, params: { blob: upload_details.merge(change) }, as: :json
      assert_response :unprocessable_content
    end

    sign_out
    post UPLOADS, params: { blob: upload_details }, as: :json
    assert_response :unauthorized
    assert_empty ActiveStorage::Blob.all
  end

  private

  # Stands in for Cloudflare, with [ key, when it was uploaded ] for each file
  class FakeStorage
    attr_reader :deleted

    def initialize(files)
      @files, @deleted = files, []
    end

    def bucket = Struct.new(:objects).new(@files.map { |key, time| Struct.new(:key, :last_modified).new(key, time) })
    def delete(key) = @deleted << key
  end

  def stored?(blob) = blob.service.exist?(blob.key)

  def signed(name = "photo.jpg")
    ActiveStorage::Blob.create_and_upload!(io: file_fixture(name).open, filename: name, content_type: "image/jpeg").signed_id
  end

  def add_photo(record) = Photo.create!(record: record, image: signed, small: signed, caption: "a good day")

  def upload_details
    { filename: "photo.jpg", content_type: "image/jpeg", byte_size: 2_000, checksum: Digest::MD5.base64digest("photo") }
  end
end
