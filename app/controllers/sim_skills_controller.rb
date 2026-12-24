# The pop-up with all of a Sim's skills, from "Show all" on the Skills card.
class SimSkillsController < ApplicationController
  include SidebarLayout

  def index
    @sim = Sim.where(game_save: Current.user.game_saves).find(params[:sim_id])
    return redirect_to @sim unless turbo_frame_request?

    @sim_skills = @sim.sim_skills
  end
end
