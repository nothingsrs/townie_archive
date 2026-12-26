# Once a week, deletes any photo file in Cloudflare that nothing in the database uses. Files are normally deleted
# as soon as their photo is. This catches any that couldn't be, such as when Cloudflare was down at that moment.
class LeftoverPhotosJob < ApplicationJob
  def perform(storage = ActiveStorage::Blob.service)
    return unless storage.respond_to?(:bucket) # photos on your own computer aren't in Cloudflare

    files = storage.bucket.objects.select { |file| file.last_modified < 2.days.ago }.map(&:key)
    leftovers = files - ActiveStorage::Blob.pluck(:key)

    # That many at once would mean something's wrong, such as the website using the wrong database
    raise "#{leftovers.size} of #{files.size} photo files look unused, so none were deleted" if leftovers.size > 20 && leftovers.size > files.size / 2

    leftovers.each { |key| storage.delete(key) }
  end
end
