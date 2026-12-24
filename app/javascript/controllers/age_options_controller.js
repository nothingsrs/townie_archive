import { Controller } from "@hotwired/stimulus"

// Lists only the jobs and activities the chosen age can take in the game.
// A choice that's already saved stays, even if it doesn't fit, so changing the age never loses it.
// Also shows the after-school activity for children and teens, and University for young adults and older.
export default class extends Controller {
  static targets = [ "age", "menu", "note", "schoolAge", "grownUp" ]

  connect() {
    this.originals = this.menuTargets.map((menu) => menu.cloneNode(true))
    this.update()
  }

  update() {
    const age = this.ageTarget.value
    let filtered = false

    this.menuTargets.forEach((menu, index) => {
      const kept = menu.value
      const fresh = this.originals[index].cloneNode(true)

      fresh.querySelectorAll("option[data-ages]").forEach((option) => {
        if (!option.dataset.ages.split(" ").includes(age) && option.value !== kept) {
          option.remove()
          filtered = true
        }
      })
      fresh.querySelectorAll("optgroup").forEach((group) => { if (!group.children.length) group.remove() })

      menu.replaceChildren(...fresh.children)
      menu.value = kept
      if (menu.dataset.hideWhenEmpty !== undefined) menu.closest(".field").hidden = !menu.querySelector("option[data-ages]")
      menu.dispatchEvent(new Event("change"))
    })

    if (this.hasNoteTarget) this.noteTarget.hidden = !filtered

    const grownUp = [ "young_adult", "adult", "elder" ].includes(age)
    const schoolAge = [ "child", "teen" ].includes(age)
    this.schoolAgeTargets.forEach((element) => this.toggle(element, schoolAge))
    this.grownUpTargets.forEach((element) => {
      this.toggle(element, grownUp)
      this.dispatch("changed", { target: element, prefix: "age-options" })
    })
  }

  // A hidden part of the form isn't sent, so it can't change what's saved
  toggle(element, shown) {
    element.hidden = !shown
    element.querySelectorAll("select, input").forEach((field) => { field.disabled = !shown })
  }
}
