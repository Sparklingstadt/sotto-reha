module WebAuthnRelyingParty
  private

  def relying_party
    origin = ENV["SITE_URL"].presence&.chomp("/") || request.base_url
    WebAuthn::RelyingParty.new(allowed_origins: [ origin ], id: URI(origin).host, name: "そっと、リハ")
  end
end
