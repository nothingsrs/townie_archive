import { Controller } from "@hotwired/stimulus"

// Copies a piece of text, and says so on the button for a moment.
export default class extends Controller {
  static values = { text: String }

  async copy(event) {
    const button = event.currentTarget
    const label = button.dataset.label ||= button.textContent

    try {
      await navigator.clipboard.writeText(this.textValue)
      button.textContent = "Copied"
    } catch {
      button.textContent = "Couldn't copy"
    }

    clearTimeout(this.timer)
    this.timer = setTimeout(() => { button.textContent = label }, 2000)
  }

  disconnect() {
    clearTimeout(this.timer)
  }
}
