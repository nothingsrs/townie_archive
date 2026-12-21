import { Controller } from "@hotwired/stimulus"

// Hides the rows that don't match what's typed in the search box.
export default class extends Controller {
  static targets = [ "search", "row" ]

  filter() {
    const words = this.searchTarget.value.trim().toLowerCase()

    this.rowTargets.forEach((row) => {
      row.hidden = !row.textContent.toLowerCase().includes(words)
    })
  }
}
