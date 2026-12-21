import { Controller } from "@hotwired/stimulus"

// Counts ticked boxes, and locks the others once the limit is reached.
// Boxes can also list ones they can't be combined with, such as data-clashes="Devious,Vicious".
export default class extends Controller {
  static targets = [ "box", "count", "clash" ]
  static values = { max: Number }

  connect() {
    this.update()
  }

  update() {
    const chosen = this.boxTargets.filter((box) => box.checked)
    const clashes = new Set(chosen.flatMap((box) => box.dataset.clashes?.split(",") || []))

    this.boxTargets.forEach((box) => {
      box.disabled = !box.checked && (chosen.length >= this.maxValue || clashes.has(box.value))
    })
    this.countTarget.textContent = `${chosen.length} of ${this.maxValue} selected`
    this.explain([ ...clashes ].sort())
  }

  explain(clashes) {
    if (!this.hasClashTarget) return

    this.clashTarget.hidden = clashes.length === 0
    this.clashTarget.textContent = `Can't be combined with your choices: ${clashes.join(", ")}.`
  }

  clear() {
    this.boxTargets.forEach((box) => { box.checked = false })
    this.update()
  }
}
