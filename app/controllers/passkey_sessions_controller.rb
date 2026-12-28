# Signs in with a passkey that a user added earlier.
class PasskeySessionsController < ApplicationController
  include WebAuthnRelyingParty

  allow_unauthenticated_access

  def options
    options = relying_party.options_for_authentication(user_verification: "required")
    session[:passkey_authentication_challenge] = options.challenge
    render json: options
  end

  def create
    credential, passkey = relying_party.verify_authentication(
      params.require(:credential).to_unsafe_h, session.delete(:passkey_authentication_challenge).to_s, user_verification: true
    ) { |candidate| Passkey.find_by!(external_id: candidate.id) }
    return head(:unprocessable_content) unless passkey.user.allowed?

    passkey.update!(sign_count: credential.sign_count)
    render json: { url: start_session_for(passkey.user) }
  rescue WebAuthn::Error, ActiveRecord::RecordNotFound
    head :unprocessable_content
  end
end
