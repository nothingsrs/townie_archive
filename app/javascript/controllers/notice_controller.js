import { Controller } from "@hotwired/stimulus"

const SHORTEST = 5000
const PER_LETTER = 100 // so a longer message can be read to the end
const FADE = 300

// Clears the "Saved" message by itself. It waits while you're pointing at it.
export default class extends Controller {
  connect() {
    this.start()
  }

  disconnect() {
    clearTimeout(this.timer)
  }

  start() {
    clearTimeout(this.timer)
    const time = Math.max(SHORTEST, this.element.textContent.trim().length * PER_LETTER)
    this.timer = setTimeout(() => this.hide(), time)
  }

  wait() {
    clearTimeout(this.timer)
  }

  hide() {
    const still = window.matchMedia("(prefers-reduced-motion: reduce)").matches
    const { height } = this.element.getBoundingClientRect()
    const gap = parseFloat(getComputedStyle(this.element.parentElement).rowGap) || 0
    const { paddingTop, paddingBottom } = getComputedStyle(this.element)

    // Closes the space too, so the page below slides up instead of jumping
    this.element.style.overflow = "hidden"
    this.element.animate([
      { opacity: 1, height: `${height}px`, paddingTop, paddingBottom, marginBottom: "0px" },
      { opacity: 0, height: `${height}px`, paddingTop, paddingBottom, marginBottom: "0px", offset: 0.5 },
      { opacity: 0, height: "0px", paddingTop: "0px", paddingBottom: "0px", marginBottom: `-${gap}px` }
    ], { duration: still ? 0 : FADE * 2, easing: "ease-out", fill: "forwards" }).finished.then(() => this.element.remove())
  }
}
