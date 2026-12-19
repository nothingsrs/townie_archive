class WorldsController < ApplicationController
  include SidebarLayout

  def index
    @worlds_by_pack = World.order(:position).group_by(&:pack_type)
    @neighbourhood_counts = Neighbourhood.group(:world_id).count
    @lot_counts = Lot.group(:world_id).count
  end

  def show
    @world = World.find(params[:id])
    @save_lots = Current.user.open_save.lots_in(@world).to_a
  end
end
