# Gives the browser a one-time address to upload a photo to, so the file never passes through this server.
# This takes the place of Rails' own version, which lets anyone upload, even signed out.
class PhotoUploadsController < ApplicationController
  # A photo is two uploads: the big copy and the small one
  rate_limit to: 120, within: 10.minutes, by: -> { Current.user.id }, with: -> { head :too_many_requests }

  def create
    file = params.expect(blob: %i[byte_size checksum content_type])
    return head(:unprocessable_content) unless allowed?(file)

    blob = ActiveStorage::Blob.create_before_direct_upload!(
      filename: "photo.jpg", byte_size: file[:byte_size].to_i, checksum: file[:checksum], content_type: file[:content_type]
    )
    render json: { signed_id: blob.signed_id,
                   direct_upload: { url: blob.service_url_for_direct_upload, headers: blob.service_headers_for_direct_upload } }
  end

  private

  def allowed?(file)
    Photo.on? && file[:content_type] == Photo::CONTENT_TYPE && file[:byte_size].to_i.between?(1, Photo::MAX_SIZE) && file[:checksum].present?
  end

  # The script asking for this can't follow a redirect to the sign-in page
  def request_authentication = head(:unauthorized)
end
