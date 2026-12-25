# A message from a player. It's always saved, and emailed too once Site::EMAIL is filled in.
# To read the latest in the Rails console: puts Feedback.latest
class Feedback < ApplicationRecord
  MAX_LENGTH = 5000
  KINDS = { "problem" => "A problem", "idea" => "An idea", "other" => "Other" }.freeze
  STATUSES = { "open" => "Open", "planned" => "Planned", "done" => "Done", "wont_do" => "Won't do" }.freeze

  belongs_to :user

  enum :kind, KINDS.keys.index_by(&:to_sym), prefix: true, validate: true
  enum :status, STATUSES.keys.index_by(&:to_sym), prefix: true, validate: true

  validates :message, presence: true, length: { maximum: MAX_LENGTH }
  validates :note, length: { maximum: MAX_LENGTH }

  after_create_commit -> { FeedbacksMailer.received(self).deliver_later if Site::EMAIL }

  def self.latest(count = 10)
    includes(:user).order(created_at: :desc).limit(count).map(&:summary)
  end

  def summary
    <<~TEXT
      #{KINDS[kind]} from #{user.name} (#{user.email_address})
      #{created_at.to_fs(:long)}, on #{page || "an unknown page"}

      #{message}

    TEXT
  end
end
