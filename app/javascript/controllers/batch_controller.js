import { Controller } from "@hotwired/stimulus"

// Takes a link out of the list before it's saved, and keeps the count right.
export default class extends Controller {
  static targets = [ "row", "count", "submit" ]

  remove(event) {
    const row = event.currentTarget.closest("[data-batch-target='row']")
    const next = row.nextElementSibling || row.previousElementSibling
    row.remove()
    next?.querySelector("input")?.focus()
    this.update()
  }

  update() {
    const count = this.rowTargets.length

    this.countTarget.textContent = count === 1 ? "1 link" : `${count} links`
    this.submitTarget.disabled = count === 0
  }
}
