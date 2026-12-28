ENV["RAILS_ENV"] ||= "test"
ENV["AUTH_ALLOWED_GITHUB_LOGIN"] = "owner, Family-Member"
ENV.delete("SITE_URL")
require_relative "../config/environment"
require "rails/test_help"

OmniAuth.config.test_mode = true

module TestData
  def create_user(uid: "100", login: "owner", name: "テストユーザー")
    User.sign_in_with_github(uid:, login:, name:)
  end

  def create_record(user, date, **attributes)
    user.daily_records.create!(date:, has_health_record: true, sleep_hours: 7, **attributes)
  end

  def mock_github(uid: "100", login: "owner", name: "テストユーザー")
    OmniAuth.config.mock_auth[:github] = OmniAuth::AuthHash.new(provider: "github", uid:, info: { nickname: login, name: })
  end
end

class ActiveSupport::TestCase
  include TestData

  parallelize(workers: :number_of_processors)
end

class ActionDispatch::IntegrationTest
  def sign_in(**account)
    mock_github(**account)
    get "/auth/github/callback"
    User.find_by(github_uid: account.fetch(:uid, "100"))
  end
end
