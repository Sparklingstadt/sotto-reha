class Session < ApplicationRecord
  LIFETIME = 30.days

  belongs_to :user

  scope :active, -> { where(updated_at: LIFETIME.ago..) }

  # Signing in regularly keeps a session alive; at most one write per day.
  def refresh_due?
    updated_at < 1.day.ago
  end
end
