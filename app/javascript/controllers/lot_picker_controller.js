import { Controller } from "@hotwired/stimulus"

// Shows only the chosen world's lots in the Lot menu.
// Once a world is chosen, a lot has to be chosen too, so nobody saves "no lot" by accident.
export default class extends Controller {
  static targets = [ "world", "lot" ]

  connect() {
    this.noLot = this.lotTarget.options[0]
    this.noLotText = this.noLot.text
    this.groups = [ ...this.lotTarget.querySelectorAll("optgroup") ]

    const currentGroup = this.lotTarget.selectedOptions[0].closest("optgroup")
    this.worldTarget.value = currentGroup ? currentGroup.label : ""
    this.showLots()
  }

  changeWorld() {
    this.noLot.selected = true
    this.showLots()
  }

  showLots() {
    const group = this.groups.find(({ label }) => label === this.worldTarget.value)
    const chosen = this.lotTarget.value

    this.noLot.text = group ? "Choose one" : this.noLotText
    this.lotTarget.required = Boolean(group)
    this.lotTarget.replaceChildren(this.noLot, ...(group ? [ group ] : []))
    this.lotTarget.value = chosen
  }
}
