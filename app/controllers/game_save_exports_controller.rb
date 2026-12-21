class GameSaveExportsController < ApplicationController
  def show
    export = SaveExport.new(Current.user.game_saves.find(params[:game_save_id]))

    send_data export.to_xlsx, filename: export.filename, type: XlsxFile::TYPE
  end
end
