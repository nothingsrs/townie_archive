# Approving guestbook notes: show them, hide them or delete them
class GuestbookReviewsController < ApplicationController
  include SidebarLayout
  include AdminOnly
  include Pagination

  def index
    @status = GuestbookNote::STATUSES.key?(params[:status]) ? params[:status] : "waiting"
    @counts = GuestbookNote.group(:status).count
    @notes = paginate(GuestbookNote.includes(:user).where(status: @status).newest_first)
  end

  def update
    note = GuestbookNote.find(params[:id])
    from = note.status

    if note.update(params.expect(guestbook_note: %i[status]))
      redirect_to guestbook_reviews_path(status: from), notice: note.status_showing? ? "It's in the guestbook now." : "Hidden from the guestbook."
    else
      redirect_to guestbook_reviews_path(status: from), alert: note.errors.full_messages.to_sentence
    end
  end

  def destroy
    note = GuestbookNote.find(params[:id])
    note.destroy!
    redirect_to guestbook_reviews_path(status: note.status), notice: "Note deleted."
  end
end
