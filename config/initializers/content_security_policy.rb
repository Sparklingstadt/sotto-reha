Rails.application.configure do
  config.content_security_policy do |policy|
    policy.default_src :self
    policy.img_src :self, :data
    policy.object_src :none
    policy.base_uri :none
    policy.frame_ancestors :none
    policy.script_src :self
    # The dizziness chart sets bar heights inline.
    policy.style_src :self, :unsafe_inline
    # Signing in posts a form here, which redirects to GitHub.
    policy.form_action :self, "https://github.com"
  end

  config.content_security_policy_nonce_generator = ->(_request) { SecureRandom.base64(16) }
  config.content_security_policy_nonce_directives = %w[script-src]
end
