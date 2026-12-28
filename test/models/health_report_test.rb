require "test_helper"

class HealthReportTest < ActiveSupport::TestCase
  TODAY = Date.new(2026, 8, 30)

  setup do
    @light = RehabMenu.new(id: 1, name: "深呼吸", intensity: "light", duration: 5)
    @walk = RehabMenu.new(id: 2, name: "散歩", intensity: "standard", duration: 10)
  end

  def record(date, **attributes)
    DailyRecord.new(date:, sleep_hours: 7, has_health_record: true, **attributes)
  end

  def report(*records) = HealthReport.new(records, [ @light, @walk ], today: TODAY)

  def titles(*records) = report(*records).insights.map(&:title)

  test "exercise load weighs minutes by intensity and ignores deleted menus" do
    assert_equal 25, record("2026-08-30", task_ids: [ 1, 2, 999 ]).exercise_load({ 1 => @light, 2 => @walk })
  end

  test "week points include days without a record" do
    points = report(record("2026-08-24", condition: 2, mood: 4), record("2026-08-30", condition: 5)).trend_points("week")

    assert_equal 7, points.size
    assert_equal [ "8/24", 2, 4, 1 ], points.first.to_h.values
    assert_equal [ "8/25", nil, nil, 0 ], points.second.to_h.values
    assert_equal [ "8/30", 5, 3, 1 ], points.last.to_h.values
  end

  test "year points average each month" do
    points = report(record("2025-09-01", condition: 1), record("2026-08-01", condition: 2), record("2026-08-30", condition: 5)).trend_points("year")

    assert_equal %w[9月 10月 11月 12月 1月 2月 3月 4月 5月 6月 7月 8月], points.map(&:label)
    assert_equal 1, points.first.condition
    assert_equal 3.5, points.last.condition
  end

  test "stats cover the last 30 days" do
    stats = report(
      record("2026-08-29", condition: 2, mood: 3, sleep_hours: 6, task_ids: [ 1 ]),
      record("2026-08-30", condition: 4, mood: 5, sleep_hours: 8, task_ids: [ 2 ]),
      record("2026-07-01", condition: 1, mood: 1, sleep_hours: 2, task_ids: [ 2 ])
    ).stats

    assert_equal({ count: 2, condition: 3.0, mood: 4.0, sleep: 7.0, load: 25 }, stats.to_h)
  end

  test "words of distress in the diary come first" do
    insights = report(record("2026-08-29", note: "消えたい気持ちがある", condition: 1, mood: 1)).insights

    assert_equal "urgent", insights.first.tone
    assert_includes insights.first.body, "0570-064-556"
  end

  test "high mood needs short sleep or a matching diary" do
    days = %w[2026-08-28 2026-08-29 2026-08-30]

    assert_equal [ "大きな偏りは見つかっていません" ], titles(*days.map { |day| record(day, mood: 4) })
    assert_equal [ "気分の高まりを主治医と確認してみましょう" ], titles(*days.map { |day| record(day, mood: 4, sleep_hours: 5) })
    assert_equal [ "気分の高まりを主治医と確認してみましょう" ], titles(*days.map { |day| record(day, mood: 4, note: "買い物") })
  end

  test "low days, dizziness and overload are noticed" do
    @walk.duration = 15
    days = %w[2026-08-27 2026-08-28 2026-08-29 2026-08-30]
    found = titles(*days.map { |day| record(day, condition: 2, dizziness: 2, task_ids: [ 2 ]) })

    assert_equal [ "低調な日が続いています", "めまいの記録が増えています", "体調に対して運動負荷が高めです" ], found
  end

  test "asks for records when the last two weeks are empty" do
    assert_equal [ "記録を始めましょう" ], titles(record("2026-08-16"), record("2026-08-31"))
  end

  test "finds appointments around today and the latest diaries" do
    subject = report(
      record("2026-08-01", is_appointment: true), record("2026-08-28", is_appointment: true, note: "a"),
      record("2026-08-30", is_appointment: true, note: "b"), record("2026-09-05", is_appointment: true)
    )

    assert_equal TODAY, subject.next_appointment.date
    assert_equal Date.new(2026, 8, 28), subject.last_appointment.date
    assert_equal %w[b a], subject.latest_diaries.map(&:note)
  end
end
