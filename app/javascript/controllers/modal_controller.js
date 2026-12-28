import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["dialog", "focus"]

  open() {
    this.dialogTarget.hidden = false
    this.focusTarget.focus()
  }

  close() {
    this.dialogTarget.hidden = true
  }

  closeOnBackdrop(event) {
    if (event.target === this.dialogTarget) this.close()
  }
}
