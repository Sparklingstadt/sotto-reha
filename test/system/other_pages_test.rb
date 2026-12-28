require "application_system_test_case"

class OtherPagesTest < ApplicationSystemTestCase
  setup { @user = sign_in }

  test "adds and deletes a menu" do
    visit "/menus"
    click_on "メニューを追加"
    fill_in "メニュー名", with: @user.rehab_menus.first.name
    click_on "追加する"
    assert_selector ".form-error", text: "すでに存在します"
    fill_in "メニュー名", with: "朝の体操"
    click_on "追加する"
    assert_text "メニューを追加しました"
    assert_selector ".menu-row", text: "朝の体操"
    assert_no_selector ".menu-form"
    accept_confirm { click_on "朝の体操を削除" }
    assert_text "メニューを削除しました"
    assert_no_selector ".menu-row", text: "朝の体操"
  end

  test "moves through the dizziness chart" do
    today = Date.current
    create_record(@user, today, dizziness: 3)
    visit "/trends"
    click_on "週"
    assert_selector ".dizziness-column", count: 7
    all(".dizziness-column").last.click
    assert_selector ".dizziness-selection", text: "強度：強い"
    click_on "前の期間を表示"
    assert_selector ".dizziness-summary span", text: /あった日\s*0日/
    click_on "最新"
    assert_selector ".dizziness-summary span", text: /あった日\s*1日/
    click_on "年"
    assert_selector ".dizziness-column", count: 12
  end

  test "saves the visit memo and signs out" do
    visit "/visit"
    fill_in "受診メモ", with: "めまいの相談"
    assert_text "6 / 5000文字"
    click_on "メモを保存"
    assert_text "受診メモを保存しました"
    assert_equal "めまいの相談", @user.reload.visit_note

    click_on "アカウントメニュー"
    click_on "ログアウト"
    assert_selector "h1", text: "記録をひらく"
  end
end
