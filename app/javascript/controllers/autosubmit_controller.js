import { Controller } from "@hotwired/stimulus"

// Saves a small form as soon as its value changes.
export default class extends Controller {
  submit() {
    this.element.requestSubmit()
  }
}
