require "application_system_test_case"

class RecordingTest < ApplicationSystemTestCase
  setup do
    @user = sign_in
    @date = Date.current.beginning_of_month
    visit "/calendar?date=#{@date}"
  end

  test "menus and diary are saved together, once" do
    fill_in "この日の日記", with: "先に書いた日記"
    find(".calendar-heading button").click
    find(".picker-list button", text: "ゆっくり室内歩行").click
    find(".picker-list button", text: "深呼吸と姿勢リセット").click
    assert_text "合計 13分"
    click_on "記録画面へ反映"

    assert_selector ".task-checklist label", count: 2
    assert_equal "ゆっくり室内歩行", first(".task-checklist label b").text
    assert_field "この日の日記", with: "先に書いた日記"
    assert_equal 0, @user.daily_records.count

    first(".task-checklist label").click
    click_on "体調 5"
    find("button[title='低い']").click
    fill_in "睡眠時間", with: "7.5"
    select "少し", from: "めまい"
    click_on "記録を保存する"

    assert_text "記録を保存しました"
    assert_text "記録結果"
    assert_no_selector ".record-editor"
    record = @user.daily_records.sole
    walk, breath = [ "ゆっくり室内歩行", "深呼吸と姿勢リセット" ].map { |name| @user.rehab_menus.find_by!(name:).id }
    assert_equal [ [ walk, breath ], [ walk ], "先に書いた日記", 5, 2, 7.5, 1 ],
                 record.attributes.values_at("task_ids", "completed_ids", "note", "condition", "mood", "sleep_hours", "dizziness")
    # The draft is gone, so the saved result stays after a reload.
    visit "/calendar?date=#{@date}"
    assert_text "記録結果"
  end

  test "cancelling an edit restores the saved record" do
    create_record(@user, @date, note: "もとの日記", condition: 4)
    visit "/calendar?date=#{@date}"
    click_on "再編集"
    fill_in "この日の日記", with: "書きかけ"
    click_on "体調 1"
    click_on "キャンセル"
    assert_text "もとの日記"
    click_on "再編集"
    assert_field "この日の日記", with: "もとの日記"
    assert_selector ".condition-field button.active[aria-label='体調 4']"
  end

  test "what was typed survives an ended session" do
    fill_in "この日の日記", with: "消えないでほしい"
    Session.delete_all
    click_on "記録を保存する"
    assert_selector "h1", text: "記録をひらく"
    click_on "GitHubでログイン"
    assert_field "この日の日記", with: "消えないでほしい"
  end

  test "appointments and deletion" do
    click_on "この日を登録"
    assert_text "通院日を登録しました"
    fill_in "この日の日記", with: "診察"
    click_on "記録を保存する"
    assert_text "記録結果"
    accept_confirm(/通院日の登録は残ります/) { click_on "この日の記録を削除" }
    assert_text "通院日は残しています"
    assert_button "登録済み・解除する"
    assert_field "この日の日記", with: ""
  end

  test "the menu choice link follows the day picked in the calendar" do
    find(".calendar-grid button[value='#{@date + 9}']").click
    assert_selector ".record-date > span", text: "10"
    assert_current_path "/calendar?date=#{@date + 9}"
    find(".sidebar a", text: "メニュー選択").click
    assert_text "#{(@date + 9).strftime("%Y/%m/%d")} のメニューです"
  end
end
