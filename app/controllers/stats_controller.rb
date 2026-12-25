# Private numbers about how the site is used. Only admin accounts can open it,
# and admin accounts are left out of every count.
class StatsController < ApplicationController
  include SidebarLayout
  before_action :admins_only

  def show
    players = User.where(admin: false)
    saves = GameSave.where(user: players)
    @accounts = {
      "Accounts" => players.count,
      "Confirmed their email" => players.where.not(email_confirmed_at: nil).count,
      "Signed up with Discord" => Identity.where(user: players).distinct.count(:user_id),
      "Came back after their first day" => players.joins(:sessions)
        .where("sessions.created_at > users.created_at + interval '1 day'").distinct.count
    }
    @activity = {
      "Signed in, last 7 days" => signed_in_since(players, 7.days.ago),
      "Signed in, last 30 days" => signed_in_since(players, 30.days.ago),
      "Imported a spreadsheet" => Import.where(user: players).distinct.count(:user_id),
      "Feedback messages" => Feedback.where(user: players).count
    }
    @contents = {
      "Saves" => saves.count,
      "Saves with at least one Sim" => Sim.where(game_save: saves).distinct.count(:game_save_id),
      "Sims" => Sim.where(game_save: saves).count,
      "Households" => Household.where(game_save: saves).count,
      "Clubs" => Club.where(game_save: saves).count,
      "Dynasties" => Dynasty.where(game_save: saves).count,
      "Mods & CC" => Mod.where(user: players).count
    }
    @signups_by_week = weekly_signups(players)
  end

  private

  def admins_only
    head :not_found unless Current.user&.admin?
  end

  def signed_in_since(players, time)
    Session.where(user: players).where(created_at: time..).distinct.count(:user_id)
  end

  # The last 8 weeks, newest first, counting from Monday
  def weekly_signups(players)
    start = 7.weeks.ago.beginning_of_week
    counts = players.where(created_at: start..).pluck(:created_at).group_by { |time| time.beginning_of_week.to_date }.transform_values(&:size)
    (0..7).map { |weeks| (start + weeks.weeks).to_date }.reverse.map { |week| [ week, counts.fetch(week, 0) ] }
  end
end
