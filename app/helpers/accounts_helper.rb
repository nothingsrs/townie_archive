module AccountsHelper
  def account_errors(user)
    user.errors.map do |error|
      error.attribute == :password_challenge ? "That isn't your current password" : error.full_message
    end
  end

  # "2 saves, 142 Sims and 18 households"
  def account_contents(user)
    saves = user.game_saves
    [ pluralize(saves.count, "save"), pluralize(Sim.where(game_save: saves).count, "Sim"),
      pluralize(Household.where(game_save: saves).count, "household") ].to_sentence
  end
end
