# The dizziness chart for one period: 7 days, 30 days or 12 months ending at
# `cursor`, which never lies in the future.
class DizzinessReport
  Point = Data.define(:label, :display_date, :value, :detail)

  LABELS = %w[なし 少し 中くらい 強い].freeze

  attr_reader :range, :cursor

  def initialize(records, range:, cursor: nil, today: Date.current)
    @records = records.select(&:has_health_record?)
    @range = range
    @today = today
    @cursor = [ cursor || today, today ].min
  end

  def yearly? = range == "year"

  def period_start
    yearly? ? cursor.beginning_of_month << 11 : cursor - (days - 1)
  end

  def period_end
    yearly? ? cursor.end_of_month : cursor
  end

  def points
    @points ||= yearly? ? monthly_points : daily_points
  end

  def max_value
    [ yearly? ? 1 : 3, *points.map(&:value) ].max
  end

  def symptom_days = dizzy_records.size

  def strong_days = dizzy_records.count { |record| record.dizziness >= 3 }

  def latest?
    yearly? ? cursor.beginning_of_month == @today.beginning_of_month : cursor == @today
  end

  def previous_cursor
    yearly? ? cursor.beginning_of_month << 12 : cursor - days
  end

  def next_cursor
    [ yearly? ? cursor.beginning_of_month >> 12 : cursor + days, @today ].min
  end

  private

  def days = range == "week" ? 7 : 30

  def dizzy_records
    @dizzy_records ||= @records.select { |record| record.dizziness.positive? && record.date.between?(period_start, period_end) }
  end

  def monthly_points
    counts = dizzy_records.map { |record| record.date.beginning_of_month }.tally
    12.times.map do |offset|
      month = period_start >> offset
      count = counts.fetch(month, 0)
      Point.new(
        label: "#{month.month}月", display_date: "#{month.year}年#{month.month}月", value: count,
        detail: count.positive? ? "めまいあり #{count}日" : "めまいなし"
      )
    end
  end

  def daily_points
    by_date = dizzy_records.index_by(&:date)
    (period_start..period_end).map do |date|
      value = by_date[date]&.dizziness || 0
      Point.new(
        label: "#{date.month}/#{date.day}", display_date: "#{date.year}年#{date.month}月#{date.day}日", value:,
        detail: "強度：#{LABELS[value]}"
      )
    end
  end
end
