import { Controller } from "@hotwired/stimulus"

// Shows the "What do they do?" box only when Self-Employed is chosen.
export default class extends Controller {
  static targets = [ "menu", "occupation" ]

  connect() {
    this.update()
  }

  update() {
    const career = this.menuTarget.selectedOptions[0].text
    this.occupationTarget.hidden = career !== "Self-Employed"
  }
}
