# A signed link for choosing an ID and password: an invitation for a new user,
# or a reset for someone who forgot the password. It works once, for one day.
#
# Links are made with SECRET_KEY_BASE alone, so no database access is needed.
class SetupLink
  LIFETIME = 1.day

  class << self
    def invitation_token(name: nil)
      generate("invitation_id" => SecureRandom.uuid, "name" => name)
    end

    def reset_token(login_id)
      generate("login_id" => login_id.strip.downcase, "issued_at" => Time.current.to_f)
    end

    # The user the link is for, or nil when it is invalid, expired or used.
    def find_user(token)
      payload = verifier.verified(token.to_s) or return
      if payload["invitation_id"]
        User.new(invitation_id: payload["invitation_id"], name: payload["name"]) unless User.exists?(invitation_id: payload["invitation_id"])
      else
        user = User.find_by(login_id: payload["login_id"])
        user if user&.password_set_at && user.password_set_at.to_f < payload["issued_at"]
      end
    end

    private

    def generate(payload) = verifier.generate(payload, expires_in: LIFETIME)

    def verifier = Rails.application.message_verifier("setup_link")
  end
end
