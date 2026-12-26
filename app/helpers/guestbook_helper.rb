module GuestbookHelper
  # The number as an old counter, such as 000142. Screen readers get the plain number.
  def visitor_digits(number)
    digits = number.to_s.rjust(6, "0").chars.map { |digit| tag.span(digit) }
    safe_join([ tag.span(safe_join(digits), class: "counter", aria: { hidden: true }), tag.span(number_with_delimiter(number), class: "sr-only") ])
  end

  # [ words, number ]: your own number if you came in by the landing page, or how many there have been
  def visitor_line
    mine = session[:visitor_number]
    mine ? [ "You are visitor number", mine ] : [ "Visitors so far", VisitorCount.current.visits ]
  end

  # The tabs on the pages only you can see
  def private_tabs
    { "Stats" => stats_path,
      "Feedback (#{Feedback.status_open.count})" => feedback_reviews_path,
      "Guestbook (#{GuestbookNote.status_waiting.count})" => guestbook_reviews_path }
  end
end
