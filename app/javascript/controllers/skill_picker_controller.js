import { Controller } from "@hotwired/stimulus"

// Narrows the "Add skills" list in Change skills as you type. Skills with a level chosen stay visible.
export default class extends Controller {
  static targets = [ "search", "row", "empty" ]

  filter() {
    const words = this.searchTarget.value.trim().toLowerCase()
    let shown = 0
    this.rowTargets.forEach((row) => {
      const chosen = row.querySelector("select").value !== ""
      row.hidden = !(chosen || row.textContent.toLowerCase().includes(words))
      if (!row.hidden) shown++
    })
    this.emptyTarget.hidden = shown > 0
  }
}
