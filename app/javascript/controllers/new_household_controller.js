import { Controller } from "@hotwired/stimulus"

// Shows the name box when "New household" is chosen, and fills it in with the Sim's last name
// (or first name, if that's all they have) until the player types their own.
export default class extends Controller {
  static targets = [ "menu", "name", "input", "first", "last", "match" ]

  connect() {
    this.edited = this.inputTarget.value !== ""
    this.suggest()
    this.update()
  }

  update() {
    this.nameTarget.hidden = this.menuTarget.value !== "new"
  }

  suggest() {
    if (!this.edited) this.inputTarget.value = this.lastTarget.value.trim() || this.firstTarget.value.trim()
    this.findMatch()
  }

  // Emptying the box goes back to suggesting a name
  edit() {
    this.edited = this.inputTarget.value !== ""
    this.findMatch()
  }

  // Siblings often share a last name, so this offers the household that already has it
  findMatch() {
    const name = this.inputTarget.value.trim().toLowerCase()
    this.matching = [ ...this.menuTarget.options ].find((option) => {
      return Number(option.value) && option.text.toLowerCase() === name
    })

    this.matchTarget.hidden = !this.matching
    if (this.matching) this.matchTarget.querySelector("span").textContent = `You already have a household called ${this.matching.text}.`
  }

  useMatch() {
    this.menuTarget.value = this.matching.value
    this.update()
    this.menuTarget.focus()
  }
}
