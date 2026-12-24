import { Controller } from "@hotwired/stimulus"

// Shows the school and degree once a Sim is enrolled or has graduated, Distinguished only for a degree
// the chosen school specializes in, Honors only after graduating, and the university activity only while enrolled.
export default class extends Controller {
  static targets = [ "status", "school", "degree", "details", "distinguished", "honors", "activity" ]

  connect() {
    this.update()
  }

  update() {
    const shown = !this.element.hidden
    const status = this.statusTarget.value
    const studying = status !== "not_enrolled"
    this.detailsTargets.forEach((element) => { element.hidden = !studying })

    const schools = this.degreeTarget.selectedOptions[0]?.dataset.distinguishedAt?.split(" ") || []
    this.toggle(this.distinguishedTarget, studying && schools.includes(this.schoolTarget.value), true)
    this.toggle(this.honorsTarget, status === "graduated", true)
    this.toggle(this.activityTarget, shown && status === "enrolled")
  }

  // Hidden fields aren't sent; a hidden checkbox is unticked instead, so it saves as off
  toggle(element, shown, untick = false) {
    element.hidden = !shown
    element.querySelectorAll("input[type=checkbox]").forEach((box) => { if (!shown && untick) box.checked = false })
    if (!untick) element.querySelectorAll("select").forEach((field) => { field.disabled = !shown })
  }
}
