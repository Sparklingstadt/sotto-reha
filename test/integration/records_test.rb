require "test_helper"

class RecordsTest < ActionDispatch::IntegrationTest
  setup do
    travel_to Time.zone.local(2026, 8, 30, 12)
    @user = sign_in
    @menu = @user.rehab_menus.first
  end

  def save(date = "2026-08-30", **record)
    patch "/records/#{date}", params: { record: { task_ids: "", note: "", condition: 3, mood: 3, sleep_hours: "", dizziness: 0, **record } }
  end

  test "saves and shows a record" do
    save task_ids: @menu.id.to_s, completed_ids: [ @menu.id ], note: "散歩\r\nした", condition: 5, mood: 4, sleep_hours: "7.5", dizziness: 1
    assert_redirected_to "/calendar?date=2026-08-30"

    record = @user.daily_records.sole
    assert_equal [ [ @menu.id ], [ @menu.id ], "散歩\nした", 5, 4, 7.5, 1, true ],
                 record.attributes.values_at("task_ids", "completed_ids", "note", "condition", "mood", "sleep_hours", "dizziness", "has_health_record")
    follow_redirect!
    assert_select ".toast", /記録を保存しました/
    assert_select ".result-details dd", "7.5時間"
    assert_select ".result-task span", "✓"
  end

  test "out-of-range values are brought into range" do
    save condition: 99, mood: -1, sleep_hours: "100", dizziness: 9, note: "あ" * 3000
    record = @user.daily_records.sole

    assert_equal [ 5, 1, 24, 3, 2000 ], [ record.condition, record.mood, record.sleep_hours, record.dizziness, record.note.length ]
  end

  test "an impossible date is refused" do
    save "2026-02-31"
    assert_response :bad_request
    get "/calendar?date=2026-02-31"
    assert_select ".record-date small", "今日"
  end

  test "an appointment is independent of the health record" do
    patch "/records/2026-08-30/appointment", params: { active: true }
    assert_equal [ true, false ], @user.daily_records.sole.then { |record| [ record.is_appointment, record.has_health_record ] }

    save note: "診察の日"
    delete "/records/2026-08-30"
    record = @user.daily_records.sole
    assert_equal [ true, false, "" ], [ record.is_appointment, record.has_health_record, record.note ]

    patch "/records/2026-08-30/appointment", params: { active: false }
    delete "/records/2026-08-30"
    assert_equal 0, @user.daily_records.count
  end

  test "today follows the clock in Japan" do
    travel_to Time.utc(2026, 8, 30, 15, 30)
    get "/calendar"
    assert_select ".record-date > span", "31"
  end

  test "moving to another month keeps the selected day" do
    save note: "八月の日記"
    get "/calendar?date=2026-08-30&month=2026-07"
    assert_select "input[name=month][value='2026-07']"
    assert_select ".result-diary p", "八月の日記"
    get "/calendar?month=2026-07"
    assert_select "button.selected[value='2026-07-01']"
  end

  test "users never see or change each other's data" do
    save note: "ひみつの日記"
    @user.update!(visit_note: "ひみつのメモ")
    delete "/signout"
    sign_in(uid: "200", login: "family-member", name: "家族")

    %w[/calendar /plan /menus /trends /visit].each do |path|
      get path
      assert_response :success
      assert_no_match "ひみつ", response.body
    end
    delete "/menus/#{@menu.id}"
    delete "/records/2026-08-30"
    save note: "別の人"
    assert RehabMenu.exists?(@menu.id)
    assert_equal "ひみつの日記", @user.daily_records.sole.note
  end
end
