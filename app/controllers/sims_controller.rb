class SimsController < ApplicationController
  include SidebarLayout
  include Pagination

  FILTERS = %i[q age life_state relationship career activity university household dynasty club].freeze

  before_action :set_sim, except: %i[index new create]

  def index
    @sims = Current.user.open_save.sims
    @filters = params.slice(*FILTERS).permit(*FILTERS)
    @results = paginate(@sims.matching(@filters).by_name)
               .with_photos.includes(:career, :clubs, dynasty_membership: :dynasty, household: { save_lot: { lot: :world } })
  end

  def show
  end

  def new
    return redirect_to sims_path unless turbo_frame_request?

    # As in the game, a new Sim gets a household of their own unless the player picks another one
    @sim = Current.user.open_save.sims.new(household_choice: params[:household].presence || "new")
  end

  def create
    @sim = Current.user.open_save.sims.new(sim_params)

    if @sim.save
      # Adding from a household goes back there, ready to add the next one
      destination = params[:from_household].present? && @sim.household ? household_path(@sim.household) : sim_path(@sim)
      redirect_from_modal destination, notice: "#{@sim.name} added."
    else
      render :new, status: :unprocessable_content
    end
  end

  def edit
    redirect_to @sim unless turbo_frame_request?
  end

  def update
    if @sim.update(sim_params)
      redirect_from_modal sim_path(@sim), notice: "Changes saved."
    else
      render :edit, status: :unprocessable_content
    end
  end

  # Somebody else in the same save, for the Random Sim link
  def random
    redirect_to @sim.game_save.sims.where.not(id: @sim.id).order(Arel.sql("RANDOM()")).first || @sim
  end

  def confirm_destroy
    redirect_to @sim unless turbo_frame_request?
  end

  def destroy
    @sim.destroy!
    redirect_from_modal sims_path, notice: "#{@sim.name} deleted."
  end

  private

  def set_sim
    @sim = Sim.where(game_save: Current.user.game_saves).find(params[:id])
  end

  def sim_params
    params.expect(sim: [ *%i[first_name last_name pronouns age life_state
                             career_id school_activity_id university_status university degree_id distinguished honors occupation aspiration_id household_id household_choice new_household_name notes],
                         trait_ids: [] ])
  end
end
