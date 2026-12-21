class HomeController < ApplicationController
  include SidebarLayout

  def index
    @dashboard = Dashboard.new(Current.user.open_save)
  end
end
