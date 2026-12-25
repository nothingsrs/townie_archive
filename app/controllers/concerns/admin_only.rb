# For pages only admin accounts can open. Everyone else gets "not found", so the page stays hidden.
module AdminOnly
  extend ActiveSupport::Concern

  included do
    before_action :admins_only
  end

  private

  def admins_only
    head :not_found unless Current.user&.admin?
  end
end
