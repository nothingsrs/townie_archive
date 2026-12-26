class ClubsController < ApplicationController
  include SidebarLayout
  include Pagination

  FILTERS = %i[q sort size joining].freeze

  before_action :set_club, except: %i[index new create]

  def index
    @clubs = Current.user.open_save.clubs
    @filters = params.slice(*FILTERS).permit(*FILTERS)
    @results = paginate(@clubs.matching(@filters).sorted(@filters[:sort])).includes(:leader, :club_memberships)
  end

  def show
    # The leader first, then everyone else by name
    @members = @club.sims.by_name.with_photos.includes(:household, :career).partition { |sim| sim.id == @club.leader_id }.flatten
  end

  def new
    return redirect_to clubs_path unless turbo_frame_request?

    @club = Current.user.open_save.clubs.new
  end

  def create
    @club = Current.user.open_save.clubs.new(club_params)

    if @club.save
      redirect_from_modal club_path(@club), notice: "#{@club.name} added."
    else
      render :new, status: :unprocessable_content
    end
  end

  def edit
    redirect_to @club unless turbo_frame_request?
  end

  def update
    if @club.update(club_params)
      redirect_from_modal club_path(@club), notice: "Changes saved."
    else
      render :edit, status: :unprocessable_content
    end
  end

  def confirm_destroy
    redirect_to @club unless turbo_frame_request?
  end

  def destroy
    @club.destroy!
    redirect_from_modal clubs_path, notice: "#{@club.name} deleted."
  end

  private

  def set_club
    @club = Club.where(game_save: Current.user.game_saves).find(params[:id])
  end

  def club_params
    params.expect(club: %i[name leader_id description joining])
  end
end
