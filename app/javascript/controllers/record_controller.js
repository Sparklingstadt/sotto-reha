import { Controller } from "@hotwired/stimulus"
import { Turbo } from "@hotwired/turbo-rails"
import { clearDraft, readDraft, writeDraft } from "record_draft"

// The record of the selected day: switches between the saved result and the
// editor, and restores an unsaved draft.
export default class extends Controller {
  static targets = [
    "result", "editor", "taskIds", "training", "checklist", "task", "minutes", "empty",
    "condition", "conditionButton", "mood", "moodButton", "sleep", "dizziness", "note",
  ]
  static values = { draftKey: String, saved: Object, clearDraft: Boolean, planUrl: String }

  connect() {
    // The navigation is outside this frame and has to follow the selected day.
    document.querySelectorAll("[data-plan-link]").forEach((link) => { link.href = this.planUrlValue })

    if (this.clearDraftValue) clearDraft(this.draftKeyValue)
    const draft = readDraft(this.draftKeyValue)
    if (draft) {
      this.fill({ ...this.savedValue, ...draft })
      this.edit()
    }
  }

  edit() {
    this.showEditor(true)
  }

  cancel() {
    clearDraft(this.draftKeyValue)
    this.fill(this.savedValue)
    this.showEditor(false)
  }

  choosePlan() {
    this.keepDraft()
    Turbo.visit(this.planUrlValue)
  }

  // Also runs on save, so nothing is lost if saving fails or the session ended.
  // The page shown after a successful save clears it.
  keepDraft() {
    writeDraft(this.draftKeyValue, this.current())
  }

  toggleTask({ currentTarget }) {
    currentTarget.closest("label").classList.toggle("done", currentTarget.checked)
  }

  selectCondition({ currentTarget }) {
    this.choose(this.conditionTarget, this.conditionButtonTargets, currentTarget.dataset.value)
  }

  selectMood({ currentTarget }) {
    this.choose(this.moodTarget, this.moodButtonTargets, currentTarget.dataset.value)
  }

  current() {
    return {
      taskIds: this.taskIdsTarget.value.split(",").filter(Boolean).map(Number),
      completedIds: this.taskTargets.filter((task) => !task.hidden && this.checkboxOf(task).checked).map((task) => this.idOf(task)),
      note: this.noteTarget.value,
      condition: Number(this.conditionTarget.value),
      mood: Number(this.moodTarget.value),
      sleepHours: Number(this.sleepTarget.value),
      dizziness: Number(this.dizzinessTarget.value),
    }
  }

  fill(record) {
    this.fillTasks(record.taskIds, record.completedIds)
    this.choose(this.conditionTarget, this.conditionButtonTargets, record.condition)
    this.choose(this.moodTarget, this.moodButtonTargets, record.mood)
    this.sleepTarget.value = record.sleepHours || ""
    this.dizzinessTarget.value = record.dizziness
    this.noteTarget.value = record.note
  }

  fillTasks(taskIds, completedIds) {
    this.taskIdsTarget.value = taskIds.join(",")
    let minutes = 0
    let shown = 0
    this.taskTargets.forEach((task) => {
      const chosen = taskIds.includes(this.idOf(task))
      const checkbox = this.checkboxOf(task)
      task.hidden = !chosen
      checkbox.disabled = !chosen
      checkbox.checked = chosen && completedIds.includes(this.idOf(task))
      task.classList.toggle("done", checkbox.checked)
      if (chosen) {
        shown += 1
        minutes += Number(task.dataset.minutes)
      }
    })
    const order = (task) => taskIds.indexOf(this.idOf(task))
    this.taskTargets.filter((task) => !task.hidden).sort((a, b) => order(a) - order(b)).forEach((task) => this.checklistTarget.append(task))
    this.minutesTarget.textContent = minutes
    this.trainingTarget.hidden = shown === 0
    this.emptyTarget.hidden = shown > 0
  }

  choose(input, buttons, value) {
    input.value = value
    buttons.forEach((button) => {
      const active = button.dataset.value === String(value)
      button.classList.toggle("active", active)
      button.setAttribute("aria-pressed", active)
    })
  }

  showEditor(editing) {
    this.editorTarget.hidden = !editing
    if (this.hasResultTarget) this.resultTarget.hidden = editing
  }

  idOf(task) {
    return Number(task.dataset.menuId)
  }

  checkboxOf(task) {
    return task.querySelector("input")
  }
}
