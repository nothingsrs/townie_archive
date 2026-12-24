import { Controller } from "@hotwired/stimulus"

// Add and Change relationship: shows the label menu for the chosen kind, and how the label will read on the other Sim's page.
// Only the open menu is enabled, so only its label is sent.
export default class extends Controller {
  static targets = [ "panel", "hint" ]

  connect() {
    this.update()
  }

  choose(event) {
    this.panelTargets.forEach((panel) => {
      const open = panel.dataset.kind === event.target.value
      panel.hidden = !open
      panel.querySelector("select").disabled = !open
    })
    this.update()
  }

  update() {
    const select = this.element.querySelector("select[name='relationship_type_id']:not(:disabled)")
    this.hintTarget.textContent = select?.selectedOptions[0]?.dataset.hint || ""
  }
}
