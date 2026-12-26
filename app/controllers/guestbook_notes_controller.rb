# The public guestbook. Anyone can read it, and signed-in players can sign it.
class GuestbookNotesController < ApplicationController
  include SidebarLayout
  include Pagination

  layout -> { turbo_frame_request? ? "turbo_rails/frame" : "public" }

  allow_unauthenticated_access only: :index
  rate_limit to: 10, within: 1.hour, only: :create, by: -> { Current.user.id },
             with: -> { redirect_from_modal guestbook_notes_path, notice: "You've signed a few times already. Wait an hour, then try again." }

  def index
    @notes = paginate(GuestbookNote.status_showing.newest_first)
    @waiting = authenticated? ? Current.user.guestbook_notes.status_waiting.newest_first : []
  end

  def new
    return redirect_to guestbook_notes_path unless turbo_frame_request?

    @note = GuestbookNote.new(name: Current.user.name)
  end

  def create
    @note = Current.user.guestbook_notes.build(params.expect(guestbook_note: %i[message name color]))

    if @note.save
      redirect_from_modal guestbook_notes_path, notice: nil # the page says thanks above the note
    else
      render :new, status: :unprocessable_content
    end
  end

  # Players can take their own notes down
  def destroy
    Current.user.guestbook_notes.find(params[:id]).destroy!
    redirect_to guestbook_notes_path, notice: "Your note is gone."
  end
end
