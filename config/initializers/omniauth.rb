# Signing in with GitHub is optional.
Rails.application.config.x.github_sign_in = ENV["AUTH_GITHUB_ID"].present?

if Rails.application.config.x.github_sign_in
  Rails.application.config.middleware.use OmniAuth::Builder do
    provider :github, ENV["AUTH_GITHUB_ID"], ENV["AUTH_GITHUB_SECRET"]
  end
end

OmniAuth.config.logger = Rails.logger
# Show the sign-in page with a message in every environment.
OmniAuth.config.on_failure = OmniAuth::FailureEndpoint
