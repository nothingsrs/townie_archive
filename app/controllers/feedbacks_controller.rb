class FeedbacksController < ApplicationController
  include SidebarLayout

  rate_limit to: 5, within: 10.minutes, only: :create, by: -> { Current.user.id },
             with: -> { redirect_from_modal where_they_were, notice: "You've sent a few messages already. Wait 10 minutes, then try again." }

  def new
    return redirect_to root_path unless turbo_frame_request?

    @feedback = Feedback.new(kind: "problem", page: page_name)
  end

  def create
    @feedback = Current.user.feedbacks.build(params.expect(feedback: %i[kind message]).merge(page: page_name))

    if @feedback.save
      redirect_from_modal where_they_were, notice: "Thank you! We got your message."
    else
      render :new, status: :unprocessable_content
    end
  end

  private

  # The pop-up opens on top of a page, and the browser tells us which. url_from ignores other websites.
  def where_they_were
    url_from(request.referer) || root_path
  end

  # "/sims/12", without any filters or search words after it
  def page_name
    address = url_from(request.referer)
    URI(address).path.first(255) if address
  end
end
