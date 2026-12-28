require "test_helper"

class PasswordTest < ActionDispatch::IntegrationTest
  PASSWORD = "himitsu-no-kotoba"

  def sign_in_with(login_id, password) = post("/signin", params: { login_id:, password: })

  def set_up(token, login_id: "taro", password: PASSWORD, confirmation: password)
    patch "/setup", params: { token:, user: { login_id:, password:, password_confirmation: confirmation } }
  end

  test "an invitation creates one user who can sign in" do
    token = SetupLink.invitation_token(name: "たろう")
    get "/setup", params: { token: }
    assert_response :success
    set_up token, login_id: " Taro "
    assert_redirected_to "/signin"

    sign_in_with "TARO", PASSWORD
    assert_redirected_to "/calendar"
    user = User.sole
    assert_equal [ "taro", "たろう", 9 ], [ user.login_id, user.name, user.rehab_menus.count ]

    set_up token, login_id: "jiro"
    assert_response :not_found
    assert_equal 1, User.count
  end

  test "forged and expired links are refused" do
    token = SetupLink.invitation_token
    [ nil, "x", token.reverse ].each do |bad|
      get "/setup", params: { token: bad }
      assert_response :not_found
    end
    travel 25.hours
    set_up token
    assert_response :not_found
    assert_equal 0, User.count
  end

  test "weak or taken choices are explained and leave the link usable" do
    create_password_user
    token = SetupLink.invitation_token
    [ { login_id: "taro" }, { login_id: "日本" }, { login_id: "" }, { login_id: "jiro", password: "short" }, { login_id: "jiro", password: "あ" * 30 },
      { login_id: "jiro-jiro-jiro", password: "jiro-jiro-jiro" }, { login_id: "jiro", confirmation: "different" } ].each do |choice|
      set_up token, **choice
      assert_response :unprocessable_content, choice.inspect
      assert_select ".form-error"
    end
    set_up token, login_id: "jiro"
    assert_redirected_to "/signin"
  end

  test "a wrong ID and a wrong password look the same" do
    create_password_user
    bodies = [ [ "taro", "wrong" ], [ "none", "wrong" ], [ "", "" ] ].map do |login_id, password|
      sign_in_with login_id, password
      assert_response :unprocessable_content
      css_select(".signin-error").text
    end
    assert_equal 1, bodies.uniq.size
    assert_equal 0, Session.count
  end

  test "five wrong passwords lock the ID for 15 minutes" do
    create_password_user
    5.times { sign_in_with "taro", "wrong" }
    sign_in_with "taro", PASSWORD
    assert_response :unprocessable_content

    travel 16.minutes
    sign_in_with "taro", PASSWORD
    assert_redirected_to "/calendar"
  end

  test "users without a password cannot sign in with one" do
    create_user.update!(login_id: "owner")
    sign_in_with "owner", ""
    assert_response :unprocessable_content
  end

  test "changing the password needs the current one and ends other sessions" do
    user = create_password_user
    other = user.sessions.create!
    sign_in_with "taro", PASSWORD
    change = ->(current) { patch "/password", params: { user: { login_id: "taro", current_password: current, password: "atarashii-kotoba", password_confirmation: "atarashii-kotoba" } } }

    change.call("wrong")
    assert_response :unprocessable_content
    change.call(PASSWORD)
    assert_redirected_to "/calendar"
    assert_not Session.exists?(other.id)
    get "/calendar"
    assert_response :success
    delete "/signout"
    sign_in_with "taro", "atarashii-kotoba"
    assert_redirected_to "/calendar"
  end

  test "a GitHub user can add a password but stays bound to the allowlist" do
    user = sign_in
    get "/password"
    assert_select "#user_current_password", false
    patch "/password", params: { user: { login_id: "owner-id", password: PASSWORD, password_confirmation: PASSWORD } }
    delete "/signout"
    sign_in_with "owner-id", PASSWORD
    assert_redirected_to "/calendar"

    delete "/signout"
    user.update!(github_login: "removed")
    sign_in_with "owner-id", PASSWORD
    assert_response :unprocessable_content
  end

  test "a reset link works once and cannot rename the user" do
    user = create_password_user
    travel 1.minute
    token = SetupLink.reset_token("taro")
    set_up token, login_id: "other", password: "atarashii-kotoba"
    assert_redirected_to "/signin"
    assert_equal "taro", user.reload.login_id
    assert_nil User.authenticate_with_password("taro", PASSWORD)
    assert_equal user, User.authenticate_with_password("taro", "atarashii-kotoba")
    set_up token, password: "mouichido-kotoba"
    assert_response :not_found
  end

  test "the password page needs a signed-in user" do
    get "/password"
    assert_redirected_to "/signin"
  end
end
