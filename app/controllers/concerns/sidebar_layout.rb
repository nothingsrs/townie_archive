# For signed-in pages: adds the sidebar, and lets forms open as pop-ups.
module SidebarLayout
  extend ActiveSupport::Concern

  included do
    layout -> { turbo_frame_request? ? "turbo_rails/frame" : "sidebar" }
  end

  private

  # A redirect from inside a pop-up would only change the pop-up,
  # so this tells the whole page to move instead.
  def redirect_from_modal(path, notice:)
    respond_to do |format|
      format.html { redirect_to path, notice: notice }
      format.turbo_stream do
        flash[:notice] = notice
        render turbo_stream: turbo_stream.action(:redirect, path)
      end
    end
  end
end
