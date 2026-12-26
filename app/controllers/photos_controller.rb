# The photo pop-up, for anything that can have a photo: /photos/sim/12/edit
class PhotosController < ApplicationController
  include SidebarLayout

  before_action :set_photo
  before_action -> { redirect_to page unless turbo_frame_request? && Photo.on? }, only: :edit
  before_action -> { redirect_to page }, only: :update, unless: -> { Photo.on? }

  def edit
  end

  def update
    @photo.assign_attributes(photo_params)
    return redirect_from_modal(page, notice: "Photo saved.") if @photo.save

    show_again @photo.errors.full_messages.to_sentence
  rescue ActiveStorage::FileNotFoundError, ActiveSupport::MessageVerifier::InvalidSignature, ActiveRecord::RecordNotFound
    show_again "The photo didn't finish uploading. Choose it again."
  end

  def destroy
    @photo.destroy! if @photo.persisted?
    redirect_from_modal page, notice: "Photo removed."
  end

  private

  def set_photo
    @record = Photo.find_record(Current.user, params[:kind], params[:record_id])
    @photo = Photo.find_by(record: @record) || Photo.new(record: @record)
  end

  # Pets don't have a page of their own
  def page = polymorphic_path(@record.is_a?(Pet) ? @record.household : @record)

  # Without a new picture, only the words change
  def photo_params
    params.expect(photo: %i[image small caption focus_x focus_y]).reject { |name, value| name != "caption" && value.blank? }
  end

  # Starts again from the photo that's saved, keeping the words that were typed
  def show_again(problem)
    @problem = problem
    set_photo
    @photo.caption = params.dig(:photo, :caption)
    render :edit, status: :unprocessable_content
  end
end
