# Tells you there's a new note to approve
class GuestbookMailer < ApplicationMailer
  def signed(note)
    mail to: Site::EMAIL, subject: "#{Site::NAME} guestbook: a note from #{note.name}",
         body: "#{note.name} wrote:\n\n#{note.message}\n\nNobody else can see it until you approve it: #{guestbook_reviews_url}\n", content_type: "text/plain"
  end
end
