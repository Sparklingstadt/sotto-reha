require "test_helper"

class AuthenticationTest < ActionDispatch::IntegrationTest
  test "every page needs a signed-in user" do
    %w[/calendar /plan /menus /trends /visit].each do |path|
      get path
      assert_redirected_to "/signin", path
    end
    patch "/records/2026-08-30", params: { record: { condition: 5 } }
    assert_redirected_to "/signin"
    post "/passkeys/options", as: :json
    assert_response :unauthorized
  end

  test "signing in creates the default menus once" do
    user = sign_in
    assert_redirected_to "/calendar"
    assert_equal 9, user.rehab_menus.count

    user.rehab_menus.destroy_all
    delete "/signout"
    sign_in
    assert_equal 0, user.rehab_menus.count
    assert_equal 1, User.count
  end

  test "an account outside the allowlist is refused" do
    sign_in(uid: "999", login: "stranger")

    assert_redirected_to "/signin?error=denied"
    assert_equal 0, User.count
    get "/calendar"
    assert_redirected_to "/signin"
  end

  test "signing in returns to the requested page" do
    get "/calendar?date=2026-08-01"
    sign_in
    assert_redirected_to "/calendar?date=2026-08-01"
  end

  test "signing out ends the session on the server" do
    sign_in
    cookie = cookies[Authentication::COOKIE.to_s]
    delete "/signout"
    assert_equal 0, Session.count

    cookies[Authentication::COOKIE.to_s] = cookie
    get "/calendar"
    assert_redirected_to "/signin"
  end

  test "sessions last 30 days from the last visit" do
    sign_in
    travel 29.days
    get "/calendar"
    assert_response :success
    travel 29.days
    get "/calendar"
    assert_response :success
    travel 31.days
    get "/calendar"
    assert_redirected_to "/signin"
  end
end
