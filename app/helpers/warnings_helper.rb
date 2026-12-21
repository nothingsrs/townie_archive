module WarningsHelper
  # A warning with a Dismiss button, or nothing if the player has dismissed it.
  # It comes back when the situation is different, so pass whatever should make that happen.
  #
  #   <%= dismissible_warning :club_size, club, situation: club.sims.size do %> ... <% end %>
  def dismissible_warning(name, record, situation:, &content)
    warning = warning_params(name, record, situation)
    render "shared/warning", **warning, content: capture(&content) unless warning_dismissed?(warning)
  end

  # What a Dismiss button sends
  def warning_params(name, record, situation)
    { key: "#{name}-#{record.id}", situation: Digest::SHA256.hexdigest(Array(situation).flatten.join(",")).first(16) }
  end

  def warning_dismissed?(warning)
    dismissed_warnings[warning[:key]] == warning[:situation]
  end

  private

  def dismissed_warnings
    @dismissed_warnings ||= DismissedWarning.where(user: Current.user).pluck(:key, :situation).to_h
  end
end
