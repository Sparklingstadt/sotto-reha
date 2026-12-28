require "test_helper"

class DizzinessReportTest < ActiveSupport::TestCase
  TODAY = Date.new(2026, 8, 30)

  def record(date, dizziness, health: true) = DailyRecord.new(date:, dizziness:, has_health_record: health)

  def report(range, cursor: nil, records: [ record("2026-08-24", 1), record("2026-08-30", 3), record("2026-08-29", 2, health: false) ])
    DizzinessReport.new(records, range:, cursor:, today: TODAY)
  end

  test "a week shows each day's strength" do
    week = report("week")

    assert_equal [ 1, 0, 0, 0, 0, 0, 3 ], week.points.map(&:value)
    assert_equal "強度：強い", week.points.last.detail
    assert_equal [ 2, 1 ], [ week.symptom_days, week.strong_days ]
    assert_predicate week, :latest?
  end

  test "a year counts days per month" do
    year = report("year")

    assert_equal 12, year.points.size
    assert_equal [ "8月", 2, "めまいあり 2日" ], year.points.last.to_h.values_at(:label, :value, :detail)
    assert_equal Date.new(2025, 9, 1), year.period_start
  end

  test "periods move by their own length and stop at today" do
    week = report("week", cursor: Date.new(2026, 8, 25))

    assert_equal Date.new(2026, 8, 18), week.previous_cursor
    assert_equal TODAY, week.next_cursor
    assert_equal TODAY, report("month", cursor: Date.new(2030, 1, 1)).cursor
    assert_equal Date.new(2025, 8, 1), report("year").previous_cursor
  end
end
