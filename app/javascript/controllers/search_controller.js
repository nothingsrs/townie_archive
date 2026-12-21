import { Controller } from "@hotwired/stimulus"

// Searches while you type. The arrow keys move through the results, and Enter opens the first one.
export default class extends Controller {
  static targets = [ "input", "form", "results" ]

  disconnect() {
    clearTimeout(this.timer)
  }

  type() {
    this.waiting = true
    clearTimeout(this.timer)
    this.timer = setTimeout(() => this.formTarget.requestSubmit(), 200)
  }

  // New results have arrived
  loaded() {
    this.waiting = false
  }

  enter(event) {
    const first = this.links[0]
    if (this.waiting || !first) return // lets the form search right away

    event.preventDefault()
    first.click()
  }

  move(event) {
    const links = this.links
    if (links.length === 0) return

    event.preventDefault()
    const step = event.key === "ArrowDown" ? 1 : -1
    const next = links.indexOf(document.activeElement) + step

    if (next < 0) this.inputTarget.focus()
    else links[Math.min(next, links.length - 1)].focus()
  }

  get links() {
    return [ ...this.resultsTarget.querySelectorAll("a") ]
  }
}
