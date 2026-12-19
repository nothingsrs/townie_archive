import { Controller } from "@hotwired/stimulus"

// Opens a pop-up as soon as it arrives on the page, and empties it when it closes.
export default class extends Controller {
  connect() {
    if (!this.element.open) this.element.showModal()
  }

  close() {
    this.element.close()
  }

  clear() {
    const frame = this.element.closest("turbo-frame")
    frame.removeAttribute("src")
    frame.replaceChildren()
  }
}
