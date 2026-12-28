import { Controller } from "@hotwired/stimulus"
import { passkeyErrorMessage, signInWithPasskey, supportsPasskey } from "passkey"

export default class extends Controller {
  static targets = ["button", "error"]
  static values = { optionsUrl: String, url: String }

  connect() {
    this.element.hidden = !supportsPasskey()
  }

  async signIn() {
    this.busy(true)
    this.errorTarget.hidden = true
    try {
      window.location.href = await signInWithPasskey(this.optionsUrlValue, this.urlValue)
    } catch (error) {
      this.errorTarget.textContent = passkeyErrorMessage(error)
      this.errorTarget.hidden = false
      this.busy(false)
    }
  }

  busy(busy) {
    this.buttonTarget.disabled = busy
    this.buttonTarget.textContent = busy ? "確認しています…" : "パスキーでログイン"
  }
}
