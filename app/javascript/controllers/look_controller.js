import { Controller } from "@hotwired/stimulus"

// "Change this page's look": shows each choice on the Sim's or household's page straight away.
// Closing the pop-up without saving puts the page back how it was.
export default class extends Controller {
  static targets = [ "choice", "tab" ]

  connect() {
    this.page = document.querySelector(".look-page")
    this.before = this.look
  }

  disconnect() {
    if (!this.done) this.show(this.before)
  }

  // { colors: "grape", background: "stars", letters: "bubble" }
  get look() {
    const chosen = this.choiceTargets.filter((choice) => choice.checked)
    return Object.fromEntries(chosen.map((choice) => [ choice.dataset.part, choice.value ]))
  }

  preview() {
    this.show(this.look)
  }

  // Never the colors that are already there, so something always changes
  surprise() {
    for (const [ part, choices ] of Object.entries(this.parts)) {
      const others = part === "colors" ? choices.filter((choice) => !choice.checked) : choices
      others[Math.floor(Math.random() * others.length)].checked = true
    }
    this.preview()
  }

  // The first choice of each part is the standard one
  standard() {
    Object.values(this.parts).forEach((choices) => { choices[0].checked = true })
    this.preview()
  }

  open({ currentTarget }) {
    this.element.dataset.tab = currentTarget.dataset.tab
    this.tabTargets.forEach((tab) => tab.setAttribute("aria-pressed", tab === currentTarget))
  }

  saved({ detail }) {
    if (detail.success) this.done = true
  }

  get parts() {
    return this.choiceTargets.reduce((parts, choice) => {
      (parts[choice.dataset.part] ||= []).push(choice)
      return parts
    }, {})
  }

  show(look) {
    Object.assign(this.element.dataset, look)
    if (this.page) Object.assign(this.page.dataset, look)
  }
}
