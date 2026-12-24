import { Controller } from "@hotwired/stimulus"

// The trait picker: two tabs, a search on each, traits for the Sim's age only (plus any already chosen),
// a count of Personality/CAS traits against the game's limit, and a reminder when there are more.
// Personality/CAS traits that conflict with a chosen one are locked, as the game does.
// In Add a Sim, the age comes from the form's Age menu, so it can change while picking.
const AGE_NAMES = { infant: "infants", toddler: "toddlers", child: "children", teen: "teens", young_adult: "young adults", adult: "adults", elder: "elders" }

export default class extends Controller {
  static targets = [ "tab", "panel", "search", "group", "chip", "casCount", "earnedCount", "reminder", "empty", "clash" ]
  static values = { age: String, limits: Object }

  connect() {
    this.refresh = this.refresh.bind(this)
    this.ageField = this.element.closest("form")?.querySelector("[name='sim[age]']")
    this.ageField?.addEventListener("change", this.refresh)
    this.refresh()
  }

  disconnect() {
    this.ageField?.removeEventListener("change", this.refresh)
  }

  get age() {
    return this.ageField?.value || this.ageValue
  }

  refresh() {
    this.update()
    this.filter()
  }

  show(event) {
    const key = event.currentTarget.dataset.panel
    this.tabTargets.forEach((tab) => tab.setAttribute("aria-selected", tab.dataset.panel === key))
    this.panelTargets.forEach((panel) => { panel.hidden = panel.dataset.panel !== key })
  }

  filter() {
    this.panelTargets.forEach((panel) => {
      const words = panel.querySelector("[data-trait-picker-target='search']").value.trim().toLowerCase()
      let shown = 0

      panel.querySelectorAll("[data-trait-picker-target='group']").forEach((group) => {
        let groupShown = 0
        group.querySelectorAll("[data-trait-picker-target='chip']").forEach((chip) => {
          const box = chip.querySelector("input")
          const fits = chip.dataset.ages.split(" ").includes(this.age)
          const matches = chip.textContent.toLowerCase().includes(words)
          chip.hidden = !(matches && (fits || box.checked))
          if (!chip.hidden) groupShown++
        })
        group.hidden = groupShown === 0
        shown += groupShown
      })

      panel.querySelector("[data-trait-picker-target='empty']").hidden = shown > 0
    })
  }

  update() {
    const chosen = this.chipTargets.map((chip) => chip.querySelector("input")).filter((box) => box.checked)
    const cas = chosen.filter((box) => box.dataset.kind === "cas").length
    const limit = this.limitsValue[this.age]

    this.casCountTarget.textContent = `${cas} of ${limit}`
    this.earnedCountTarget.textContent = chosen.length - cas
    this.reminderTarget.hidden = cas <= limit
    this.lockClashes()
    this.reminderTarget.textContent = `That's ${cas} Personality/CAS traits. The game allows ${limit} for ${AGE_NAMES[this.age]} without mods. It still saves, so keep them if you use a mod.`
  }

  lockClashes() {
    const chosen = this.chipTargets.filter((chip) => chip.querySelector("input").checked)
    const clashes = new Set(chosen.flatMap((chip) => chip.dataset.clashes?.split(",").filter(Boolean) || []))

    this.chipTargets.forEach((chip) => {
      const box = chip.querySelector("input")
      if (box.dataset.kind === "cas") box.disabled = !box.checked && clashes.has(chip.dataset.name)
    })
    this.clashTarget.hidden = clashes.size === 0
    this.clashTarget.textContent = `Can't be combined with your choices: ${[ ...clashes ].sort().join(", ")}.`
  }
}
