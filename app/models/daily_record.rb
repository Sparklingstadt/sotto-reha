class DailyRecord < ApplicationRecord
  NOTE_LIMIT = 2000
  HEALTH_DEFAULTS = {
    task_ids: [], completed_ids: [], note: "", condition: 3, mood: 3,
    sleep_hours: 0, dizziness: 0, has_health_record: false
  }.freeze

  belongs_to :user

  normalizes :note, with: ->(note) { note.gsub("\r\n", "\n").first(NOTE_LIMIT) }

  validates :date, presence: true, uniqueness: { scope: :user_id }
  validates :condition, :mood, inclusion: { in: 1..5 }
  validates :sleep_hours, inclusion: { in: 0..24 }
  validates :dizziness, inclusion: { in: 0..3 }

  # An appointment on the same day is kept when the health record is deleted.
  def clear_health_record!
    is_appointment? ? update!(HEALTH_DEFAULTS) : destroy!
  end

  def exercise_load(menus_by_id)
    task_ids.sum { |id| menus_by_id[id]&.exercise_load || 0 }
  end

  # The menus chosen for the day, in the order they were chosen. Deleted menus
  # are skipped.
  def tasks(menus_by_id)
    task_ids.filter_map { |id| menus_by_id[id] }
  end

  # The part of a record that the browser can hold as an unsaved draft.
  def as_draft
    {
      taskIds: task_ids, completedIds: completed_ids, note:, condition:, mood:,
      sleepHours: sleep_hours, dizziness:
    }
  end
end
