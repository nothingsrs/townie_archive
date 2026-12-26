class WorldsController < ApplicationController
  include SidebarLayout

  def index
    @worlds_by_pack = World.order(:position).group_by(&:pack_type)
    @neighbourhood_counts = Neighbourhood.group(:world_id).count
    @lot_counts = Lot.group(:world_id).count
    @household_counts = Current.user.open_save.households.joins(save_lot: :lot).group("lots.world_id").count
  end

  def show
    @world = World.find(params[:id])
    @save_lots = Current.user.open_save.lots_in(@world).includes(:units, households: :sims).to_a
  end
end
