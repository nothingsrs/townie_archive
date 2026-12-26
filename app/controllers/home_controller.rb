# The dashboard for signed-in players. Signed-out visitors get the landing page instead,
# which is also what search engines and link previews see.
class HomeController < ApplicationController
  include SidebarLayout
  include VisitorCounting

  allow_unauthenticated_access only: :index
  prepend_before_action :show_landing_page, only: :index

  def index
    @dashboard = Dashboard.new(Current.user.open_save)
  end

  private

  def show_landing_page
    return if authenticated?

    count_visit
    render :landing, layout: "landing"
  end
end
