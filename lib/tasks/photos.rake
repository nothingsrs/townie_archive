# Tries the Cloudflare R2 settings before the live website uses them. Run it on your own computer: bin/rails photos:check
# It asks for the four values and never saves them.
namespace :photos do
  desc "Check that photos can be uploaded to Cloudflare R2"
  task check: :environment do
    require "io/console"
    require "net/http"

    print "Bucket name: "
    ENV["R2_BUCKET"] = $stdin.gets.strip
    print "Endpoint (https://….r2.cloudflarestorage.com): "
    ENV["R2_ENDPOINT"] = $stdin.gets.strip
    ENV["R2_ACCESS_KEY_ID"] = $stdin.getpass("Access Key ID (hidden as you paste): ").strip
    ENV["R2_SECRET_ACCESS_KEY"] = $stdin.getpass("Secret Access Key (hidden as you paste): ").strip

    settings = ActiveSupport::ConfigurationFile.parse(Rails.root.join("config/storage.yml"))
    bucket = ActiveStorage::Service.configure(:r2, settings)
    key, words = "check-#{SecureRandom.hex(8)}", "Hello from Townie Archive"
    checksum = OpenSSL::Digest::MD5.base64digest(words)
    details = { content_type: "image/jpeg", content_length: words.bytesize, checksum: checksum }
    passed = true
    report = ->(name, ok, hint) { puts "#{ok ? "  OK    " : "  FAILED"}  #{name}#{". #{hint}" unless ok}"; passed &&= ok }

    puts
    begin
      address = URI(bucket.url_for_direct_upload(key, expires_in: 5.minutes, **details))
      headers = bucket.headers_for_direct_upload(key, filename: ActiveStorage::Filename.new("photo.jpg"), disposition: :inline, **details)

      Net::HTTP.start(address.host, address.port, use_ssl: true) do |http|
        sent = http.request(Net::HTTP::Put.new(address, headers).tap { |request| request.body = words })
        report.call "Uploading a file", sent.is_a?(Net::HTTPSuccess), "Cloudflare answered #{sent.code}. Check the keys, and that the token can read and write this bucket."

        [ "https://towniearchive.com", "https://www.towniearchive.com" ].each do |website|
          asking = { "Origin" => website, "Access-Control-Request-Method" => "PUT",
                     "Access-Control-Request-Headers" => headers.keys.map(&:downcase).sort.join(",") }
          answer = http.request(Net::HTTP::Options.new(address, asking))
          allowed = answer["Access-Control-Allow-Origin"].in?([ website, "*" ])
          report.call "Letting #{website.delete_prefix("https://")} upload", allowed, "Check the bucket's CORS policy."
        end
      end

      shown_at = URI(bucket.url(key, expires_in: 2.days, time: Time.now.utc.beginning_of_day, disposition: :inline,
                                filename: ActiveStorage::Filename.new("photo.jpg"), content_type: "image/jpeg"))
      shown = Net::HTTP.get_response(shown_at)
      report.call "Showing it", shown.body == words, "Cloudflare answered #{shown.code}."

      saved = Net::HTTP.get_response(shown_at, { "Origin" => "https://towniearchive.com" })
      report.call "Letting players download all their photos", saved["Access-Control-Allow-Origin"].in?([ "https://towniearchive.com", "*" ]),
                  "Add GET to the bucket's CORS policy."

      bucket.delete(key)
      report.call "Deleting it", !bucket.exist?(key), "The token may only be able to read."
    rescue StandardError => error
      report.call "Connecting", false, error.message
    end

    puts
    puts passed ? "Everything works. Put the same four values in Render." : "Something needs fixing first. Nothing was saved."
  end
end
