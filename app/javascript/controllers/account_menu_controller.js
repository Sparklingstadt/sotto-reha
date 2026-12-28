import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["button", "list"]

  toggle() {
    this.open(this.listTarget.hidden)
  }

  close() {
    this.open(false)
  }

  closeOutside(event) {
    if (!this.element.contains(event.target)) this.close()
  }

  open(open) {
    this.listTarget.hidden = !open
    this.buttonTarget.setAttribute("aria-expanded", open)
  }
}
