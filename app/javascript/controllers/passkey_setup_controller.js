import { Controller } from "@hotwired/stimulus"
import { canSetUpPasskeyOnThisDevice, passkeyErrorMessage, registerPasskey } from "passkey"
import { showToast } from "toast"

export default class extends Controller {
  static values = { optionsUrl: String, url: String }

  async connect() {
    this.element.hidden = !(await canSetUpPasskeyOnThisDevice())
  }

  async register() {
    try {
      await registerPasskey(this.optionsUrlValue, this.urlValue)
      showToast("パスキーを設定しました。次回からパスキーでログインできます")
    } catch (error) {
      showToast(passkeyErrorMessage(error))
    }
  }
}
