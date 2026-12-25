# Pages anyone can read, signed in or not
class PagesController < ApplicationController
  allow_unauthenticated_access
  layout "pages"

  def about
  end

  def help
  end

  def terms
  end

  def privacy
  end

  def updates
  end
end
