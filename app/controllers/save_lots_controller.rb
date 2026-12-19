class SaveLotsController < ApplicationController
  include SidebarLayout

  def update
    @save_lot = SaveLot.where(game_save: Current.user.game_saves).find(params[:id])
    @world = @save_lot.world

    if @save_lot.update(save_lot_params)
      respond_to do |format|
        format.html { redirect_to @world }
        format.turbo_stream
      end
    else
      redirect_to @world, alert: @save_lot.errors.full_messages.to_sentence
    end
  end

  private

  def save_lot_params
    params.expect(save_lot: %i[build_status])
  end
end
