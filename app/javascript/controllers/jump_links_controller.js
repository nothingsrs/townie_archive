import { Controller } from "@hotwired/stimulus"

// Marks the dashboard jump link for the section you're reading, so the sticky bar shows where you are
export default class extends Controller {
  static targets = [ "link" ]

  connect() {
    this.sections = this.linkTargets.map((link) => document.getElementById(link.hash.slice(1))).filter(Boolean)
    this.onScroll = () => {
      if (this.frame) return
      this.frame = requestAnimationFrame(() => { this.frame = null; this.update() })
    }
    window.addEventListener("scroll", this.onScroll, { passive: true })
    this.update()
  }

  disconnect() {
    window.removeEventListener("scroll", this.onScroll)
    if (this.frame) cancelAnimationFrame(this.frame)
  }

  // The current section is the last one whose top has passed just below the bar.
  // At the very bottom of the page, the last section counts even if it's short.
  update() {
    const line = this.element.getBoundingClientRect().bottom + 40
    const atBottom = window.innerHeight + window.scrollY >= document.documentElement.scrollHeight - 2
    const passed = this.sections.filter((section) => section.getBoundingClientRect().top <= line)
    const current = atBottom ? this.sections.at(-1) : (passed.at(-1) || this.sections[0])

    this.linkTargets.forEach((link) => {
      if (current && link.hash === `#${current.id}`) link.setAttribute("aria-current", "true")
      else link.removeAttribute("aria-current")
    })
  }
}
