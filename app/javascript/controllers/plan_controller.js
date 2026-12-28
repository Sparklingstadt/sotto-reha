import { Controller } from "@hotwired/stimulus"
import { Turbo } from "@hotwired/turbo-rails"
import { readDraft, writeDraft } from "record_draft"

// Chooses the day's menus. The choice goes into the draft, not to the server.
export default class extends Controller {
  static targets = ["menu", "count", "total", "apply"]
  static values = { draftKey: String, saved: Object, calendarUrl: String }

  connect() {
    this.base = { ...this.savedValue, ...readDraft(this.draftKeyValue) }
    const available = this.menuTargets.map((menu) => this.idOf(menu))
    this.selected = this.base.taskIds.filter((id) => available.includes(id))
    this.render()
  }

  toggle({ currentTarget }) {
    const id = this.idOf(currentTarget)
    this.selected = this.selected.includes(id) ? this.selected.filter((item) => item !== id) : [...this.selected, id]
    this.render()
  }

  apply() {
    writeDraft(this.draftKeyValue, {
      ...this.base,
      taskIds: this.selected,
      completedIds: this.base.completedIds.filter((id) => this.selected.includes(id)),
    })
    Turbo.visit(this.calendarUrlValue)
  }

  render() {
    let total = 0
    this.menuTargets.forEach((menu) => {
      const selected = this.selected.includes(this.idOf(menu))
      if (selected) total += Number(menu.dataset.minutes)
      menu.classList.toggle("selected", selected)
      menu.setAttribute("aria-pressed", selected)
      menu.querySelector(".picker-check").textContent = selected ? "✓" : ""
    })
    this.countTarget.textContent = this.selected.length
    this.totalTarget.textContent = total
    this.applyTarget.disabled = this.selected.length === 0
  }

  idOf(menu) {
    return Number(menu.dataset.menuId)
  }
}
