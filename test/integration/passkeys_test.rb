require "test_helper"
require "webauthn/fake_client"

class PasskeysTest < ActionDispatch::IntegrationTest
  setup do
    host! "www.example.com"
    @client = WebAuthn::FakeClient.new("http://www.example.com")
  end

  def register
    post "/passkeys/options", as: :json
    options = response.parsed_body
    post "/passkeys", params: { credential: @client.create(challenge: options["challenge"], rp_id: options["rp"]["id"], user_verified: true) }, as: :json
  end

  def authenticate(**overrides)
    post "/passkey_session/options", as: :json
    credential = @client.get(challenge: response.parsed_body["challenge"], rp_id: "www.example.com", user_verified: true, **overrides)
    post "/passkey_session", params: { credential: }, as: :json
    credential
  end

  test "a registered passkey signs its owner in" do
    user = sign_in
    register
    assert_response :created
    delete "/signout"

    authenticate
    assert_response :success
    assert_equal "/calendar", response.parsed_body["url"]
    assert_equal user, Session.last.user
    get "/calendar"
    assert_response :success
  end

  test "an unverified, unknown or replayed passkey is refused" do
    sign_in
    register
    delete "/signout"

    authenticate(user_verified: false)
    assert_response :unprocessable_content

    credential = authenticate
    delete "/signout"
    post "/passkey_session", params: { credential: }, as: :json
    assert_response :unprocessable_content

    Passkey.delete_all
    authenticate
    assert_response :unprocessable_content
    assert_equal 0, Session.count
  end

  test "a user removed from the allowlist cannot use a passkey" do
    user = sign_in
    register
    delete "/signout"
    user.update!(github_login: "removed")

    authenticate
    assert_response :unprocessable_content
  end
end
