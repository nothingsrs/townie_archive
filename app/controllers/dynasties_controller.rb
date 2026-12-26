class DynastiesController < ApplicationController
  include SidebarLayout
  include Pagination

  FILTERS = %i[q sort ideal skill].freeze

  before_action :set_dynasty, except: %i[index new create]

  def index
    @dynasties = Current.user.open_save.dynasties
    @filters = params.slice(*FILTERS).permit(*FILTERS)
    @results = paginate(@dynasties.matching(@filters).sorted(@filters[:sort])).includes(dynasty_memberships: :sim)
  end

  def show
    # The head and heir first, and outcasts last
    roles = DynastyMembership.roles.keys
    @memberships = @dynasty.dynasty_memberships.includes(sim: [ :household, Photo::SMALL ])
                           .sort_by { |membership| [ roles.index(membership.role), membership.sim.name.downcase ] }
  end

  def new
    return redirect_to dynasties_path unless turbo_frame_request?

    @dynasty = Current.user.open_save.dynasties.new
  end

  def create
    @dynasty = Current.user.open_save.dynasties.new(params.expect(dynasty: %i[name generation prestige unity head_id]))

    if @dynasty.save
      redirect_from_modal dynasty_path(@dynasty), notice: "#{@dynasty.name} added."
    else
      render :new, status: :unprocessable_content
    end
  end

  def edit
    redirect_to @dynasty unless turbo_frame_request?
  end

  def update
    if @dynasty.update(params.expect(dynasty: %i[name generation prestige unity]))
      redirect_from_modal dynasty_path(@dynasty), notice: "Changes saved."
    else
      render :edit, status: :unprocessable_content
    end
  end

  def confirm_destroy
    redirect_to @dynasty unless turbo_frame_request?
  end

  def destroy
    @dynasty.destroy!
    redirect_from_modal dynasties_path, notice: "#{@dynasty.name} deleted."
  end

  private

  def set_dynasty
    @dynasty = Dynasty.where(game_save: Current.user.game_saves).find(params[:id])
  end
end
