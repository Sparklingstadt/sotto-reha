import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  submit(event) {
    if (event.target.value) this.element.requestSubmit()
  }

  // Enter in a field would press the form's first button.
  ignore(event) {
    if (event.target.matches("input")) event.preventDefault()
  }
}
