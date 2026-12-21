import { Controller } from "@hotwired/stimulus"

// Shows the name of the chosen file. The file box covers the whole area, so dropping a file works by itself.
export default class extends Controller {
  static targets = [ "input", "name" ]

  connect() {
    this.prompt = this.nameTarget.textContent
  }

  show() {
    this.nameTarget.textContent = this.inputTarget.files[0]?.name || this.prompt
  }
}
