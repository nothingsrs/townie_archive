import { Controller } from "@hotwired/stimulus"

// A text box with a menu of suggestions. Any other answer can be typed instead.
export default class extends Controller {
  static targets = [ "input", "list", "option" ]

  // Clicking shows every suggestion, even when the box already has an answer
  open() {
    this.show(this.optionTargets)
  }

  filter() {
    const typed = this.inputTarget.value.trim().toLowerCase()
    this.show(this.optionTargets.filter((option) => option.textContent.toLowerCase().includes(typed)))
  }

  show(matches) {
    this.optionTargets.forEach((option) => {
      option.hidden = !matches.includes(option)
      option.setAttribute("aria-selected", option.textContent === this.inputTarget.value)
    })
    this.highlight(null)
    this.listTarget.hidden = matches.length === 0
    this.inputTarget.setAttribute("aria-expanded", matches.length > 0)
  }

  close() {
    this.show([])
  }

  keys(event) {
    const open = !this.listTarget.hidden

    if (event.key === "ArrowDown" || event.key === "ArrowUp") {
      event.preventDefault()
      if (!open) this.open()
      this.move(event.key === "ArrowDown" ? 1 : -1)
    } else if (event.key === "Enter" && open && this.highlighted) {
      event.preventDefault() // chooses it, instead of saving the form
      this.pick(this.highlighted)
    } else if (event.key === "Escape" && open) {
      event.preventDefault() // closes the menu, and leaves the pop-up open
      event.stopPropagation()
      this.close()
    }
  }

  move(step) {
    const options = this.optionTargets.filter((option) => !option.hidden)
    const place = options.indexOf(this.highlighted)
    const next = place === -1 && step === -1 ? options.length - 1 : (place + step + options.length) % options.length
    this.highlight(options[next])
  }

  highlight(chosen) {
    this.highlighted = chosen
    this.optionTargets.forEach((option) => option.classList.toggle("highlighted", option === chosen))
    if (chosen) this.inputTarget.setAttribute("aria-activedescendant", chosen.id)
    else this.inputTarget.removeAttribute("aria-activedescendant")
  }

  keepFocus(event) {
    event.preventDefault()
  }

  choose({ currentTarget }) {
    this.pick(currentTarget)
  }

  pick(option) {
    this.inputTarget.value = option.textContent
    this.close()
  }

  leave({ relatedTarget }) {
    if (!this.element.contains(relatedTarget)) this.close()
  }
}
