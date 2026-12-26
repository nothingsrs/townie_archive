# Pieces every list page uses
module ListsHelper
  # "18 households", or "11 to 18 of 18" once there's more than one page. Needs the Pagination concern.
  def showing(noun)
    return pluralize(@match_count, noun) if @page_count == 1

    first = (@page - 1) * Pagination::PER_PAGE + 1
    "#{first} to #{[ first + Pagination::PER_PAGE - 1, @match_count ].min} of #{@match_count}"
  end

  # The first page, the last one, and the ones around the open page, with nil for each gap: [ 1, nil, 6, 7, 8, nil, 15 ]
  def page_numbers
    near = [ 1, *(@page - 1..@page + 1), @page_count ].select { |number| number.between?(1, @page_count) }.uniq
    near.each_with_object([]) { |number, list| list << nil if list.any? && number > list.last + 1; list << number }
  end

  # A Sim's initials as a small photo, until they have a real one. The color stays the same for each Sim.
  def initials_photo(sim)
    color = %w[yellow sky lilac light-pink mint][sim.id % 5]
    letters = initials(sim.name).presence || "?"
    tag.span class: "mini-photo paper-#{color}", aria: { hidden: true } do
      tag.span cutout_letters(letters), class: "mini-photo-picture"
    end
  end
end
