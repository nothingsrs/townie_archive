import { Controller } from "@hotwired/stimulus"

// Shows the values for the chosen type, and unticks any from the other types.
export default class extends Controller {
  static targets = [ "menu", "group" ]

  connect() {
    this.update()
  }

  update() {
    this.groupTargets.forEach((group) => {
      group.hidden = group.dataset.kind !== this.menuTarget.value
      if (group.hidden) group.querySelectorAll("input:checked").forEach((box) => { box.checked = false })
    })
  }
}
