# Adds a passkey to the signed-in user.
class PasskeysController < ApplicationController
  include WebAuthnRelyingParty

  def options
    options = relying_party.options_for_registration(
      user: { id: current_user.webauthn_id, name: current_user.label, display_name: current_user.label },
      exclude: current_user.passkeys.pluck(:external_id),
      authenticator_selection: { resident_key: "required", user_verification: "required" }
    )
    session[:passkey_registration_challenge] = options.challenge
    render json: options
  end

  def create
    credential = relying_party.verify_registration(
      params.require(:credential).to_unsafe_h, session.delete(:passkey_registration_challenge).to_s, user_verification: true
    )
    current_user.passkeys.create!(external_id: credential.id, public_key: credential.public_key, sign_count: credential.sign_count)
    head :created
  rescue WebAuthn::Error, ActiveRecord::RecordInvalid, ActiveRecord::RecordNotUnique
    head :unprocessable_content
  end
end
