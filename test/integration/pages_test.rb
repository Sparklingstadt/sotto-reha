require "test_helper"

class PagesTest < ActionDispatch::IntegrationTest
  setup do
    travel_to Time.zone.local(2026, 8, 30, 12)
    @user = sign_in
  end

  test "adds and deletes a menu" do
    post "/menus", params: { rehab_menu: { name: " 朝の体操 ", description: "ゆっくり", intensity: "standard", duration: 15 } }
    menu = @user.rehab_menus.find_by!(name: "朝の体操")
    assert_redirected_to "/menus"

    delete "/menus/#{menu.id}"
    assert_not RehabMenu.exists?(menu.id)
  end

  test "a rejected menu keeps the form open with the reason" do
    [ { name: "" }, { name: @user.rehab_menus.first.name }, { duration: 0 }, { intensity: "extreme" } ].each do |invalid|
      post "/menus", params: { rehab_menu: { name: "新しい", description: "", intensity: "light", duration: 5, **invalid } }
      assert_response :unprocessable_content, invalid.inspect
      assert_select ".modal-backdrop:not([hidden]) .form-error"
    end
    assert_equal 9, @user.rehab_menus.count
  end

  test "trends draw every range and keep the chosen dizziness period" do
    create_record(@user, "2026-08-20", dizziness: 3)
    { "week" => 7, "month" => 30, "year" => 12 }.each do |range, bars|
      get "/trends", params: { range: }
      assert_select ".dizziness-column", bars
      assert_select ".range-tabs .active", 1
    end
    get "/trends", params: { range: "week", until: "2026-08-22", go: "2026-08-15" }
    assert_select ".dizziness-period-label", "表示期間：2026/8/9〜2026/8/15"
    get "/trends", params: { range: "year", until: "2026-05" }
    assert_select ".dizziness-period-label", "表示期間：2025年6月〜2026年5月"
    get "/trends", params: { range: "x", until: "zzz" }
    assert_response :success
  end

  test "averages round halves up" do
    [ 3, 3, 3, 4 ].each.with_index(20) { |mood, day| create_record(@user, "2026-08-#{day}", mood:) }
    get "/trends"
    assert_select ".trend-summary b", /\A3\.3/
  end

  test "visit note is saved and records are summarised" do
    create_record(@user, "2026-08-28", note: "落ち着いていた", is_appointment: true, condition: 4)
    @user.daily_records.create!(date: "2026-09-05", is_appointment: true)
    patch "/visit", params: { user: { visit_note: "薬について聞く", github_uid: "1" } }
    follow_redirect!

    assert_equal [ "薬について聞く", "100" ], @user.reload.then { |user| [ user.visit_note, user.github_uid ] }
    assert_select ".appointment-strip b", "2026年9月5日(土)"
    assert_select ".appointment-strip small", "前回：2026/08/28"
    assert_select ".diary-list p", "落ち着いていた"
  end

  test "diary text is escaped" do
    create_record(@user, "2026-08-30", note: "<script>alert(1)</script>")
    get "/calendar"
    assert_no_match "<script>alert", response.body
  end
end
