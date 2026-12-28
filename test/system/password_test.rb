require "application_system_test_case"

class PasswordSystemTest < ApplicationSystemTestCase
  test "from invitation to calendar" do
    visit "/setup?#{{ token: SetupLink.invitation_token }.to_query}"
    fill_in "user[login_id]", with: "taro"
    fill_in "user[password]", with: "himitsu-no-kotoba"
    fill_in "user[password_confirmation]", with: "himitsu-no-kotoba"
    click_on "設定する"
    assert_text "設定しました"
    fill_in "ID", with: "taro"
    fill_in "パスワード", with: "wrong"
    click_on "ログイン", exact: true
    assert_text "IDまたはパスワードが違います"
    fill_in "パスワード", with: "himitsu-no-kotoba"
    click_on "ログイン", exact: true
    assert_selector "h1", text: "リハビリカレンダー"
    click_on "アカウントメニュー"
    click_on "パスワードを変更"
    assert_selector "h1", text: "IDとパスワード"
  end
end
