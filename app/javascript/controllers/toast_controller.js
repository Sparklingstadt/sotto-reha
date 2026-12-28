import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  connect() {
    this.timer = setTimeout(() => this.element.remove(), 2600)
  }

  disconnect() {
    clearTimeout(this.timer)
  }
}
