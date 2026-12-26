import { Controller } from "@hotwired/stimulus"

// Stops and starts the scrolling line on the landing page
export default class extends Controller {
  static targets = [ "button" ]

  toggle() {
    const paused = this.element.classList.toggle("ticker-paused")
    this.buttonTarget.textContent = paused ? "Play" : "Pause"
  }
}
