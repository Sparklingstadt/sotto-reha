import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["bar", "selection"]

  select({ currentTarget }) {
    this.barTargets.forEach((bar) => {
      bar.classList.toggle("selected", bar === currentTarget)
      bar.setAttribute("aria-pressed", bar === currentTarget)
    })
    const date = document.createElement("b")
    const detail = document.createElement("span")
    date.textContent = currentTarget.dataset.date
    detail.textContent = currentTarget.dataset.detail
    this.selectionTarget.replaceChildren(date, detail)
    this.selectionTarget.classList.add("visible")
  }
}
