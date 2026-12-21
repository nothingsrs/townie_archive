# A first guess at an entry's name and type from its link alone. Players check it before saving.
class LinkGuess
  # Parts of an address that say nothing about what it is
  SKIP = %w[posts post files file folders folder view edit download downloads d s scl fi u drive sims4 the-sims-4 mods mod cc gallery index].freeze

  def initialize(url)
    @url = url.to_s
  end

  # "https://patreon.com/posts/cottage-clutter-pack-1234567" gives "Cottage Clutter Pack".
  # Empty if nothing in the link reads like a name.
  def name
    part = path_parts.reverse.find { |text| readable?(text) }
    part.to_s.sub(/\.(package|ts4script|zip|rar|7z|html?|php)\z/i, "").tr("-_+", " ").sub(/\s\d{4,}\z/, "").squish
        .gsub(/(?<![[:alnum:]'])[[:lower:]]/) { |letter| letter.upcase }.first(200)
  end

  def kind
    case @url
    when /curseforge\.com/i then "mod"
    when /drive\.google\.com|dropbox\.com|ea\.com/i then "file"
    else "cc"
    end
  end

  private

  def path_parts
    path = @url.sub(%r{\Ahttps?://[^/]*}i, "").sub(/[?#].*\z/m, "")
    URI.decode_uri_component(path).scrub("").split("/").compact_blank
  rescue ArgumentError # a stray % sign
    []
  end

  def readable?(text)
    return false if SKIP.include?(text.downcase) || !text.match?(/[[:alpha:]]{3}/)

    # File IDs are long, with numbers mixed in and no breaks, such as 1AbC9xYz0...
    !(text.length > 14 && text.match?(/\d/) && !text.match?(/[-_.\s+]/))
  end
end
