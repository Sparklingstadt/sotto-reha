Rails.application.config.middleware.use OmniAuth::Builder do
  provider :github, ENV["AUTH_GITHUB_ID"], ENV["AUTH_GITHUB_SECRET"]
end

OmniAuth.config.logger = Rails.logger
# Show the sign-in page with a message in every environment.
OmniAuth.config.on_failure = OmniAuth::FailureEndpoint
