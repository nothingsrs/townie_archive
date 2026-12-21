import { Controller } from "@hotwired/stimulus"

// Clicks this link when its keyboard shortcut is pressed, unless a pop-up is already open.
export default class extends Controller {
  click(event) {
    if (document.querySelector("dialog[open]")) return

    event.preventDefault()
    this.element.click()
  }
}
