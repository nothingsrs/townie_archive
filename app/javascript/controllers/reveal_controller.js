import { Controller } from "@hotwired/stimulus"

// Fades sections of the landing page up as they scroll into view.
// Nothing is hidden until this runs, so the page still reads fine without JavaScript,
// and visitors who ask for reduced motion see everything straight away.
export default class extends Controller {
  connect() {
    if (window.matchMedia("(prefers-reduced-motion: reduce)").matches) return

    this.element.classList.add("reveal-ready")
    this.observer = new IntersectionObserver((entries) => {
      entries.forEach((entry) => {
        if (!entry.isIntersecting) return
        entry.target.classList.add("is-visible")
        this.observer.unobserve(entry.target)
      })
    }, { rootMargin: "0px 0px -10% 0px" })

    this.element.querySelectorAll("[data-reveal]").forEach((element, index) => {
      element.style.setProperty("--reveal-order", index % 3)
      this.observer.observe(element)
    })
  }

  disconnect() {
    this.observer?.disconnect()
  }
}
