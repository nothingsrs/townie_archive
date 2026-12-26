import { Controller } from "@hotwired/stimulus"

// Changes the colors as soon as a theme is chosen. The form itself saves the choice for next time.
export default class extends Controller {
  apply(event) {
    const button = event.submitter
    const theme = button?.value ?? new FormData(this.element).get("theme")
    document.documentElement.dataset.theme = theme

    // Keeps the picker on the Account page in step with the button in the left column
    document.querySelectorAll("input[type=radio][name=theme]").forEach((radio) => {
      radio.checked = radio.value === theme
    })

    // Dark mode and Light mode swap places, so keyboard users stay on the button
    if (button) requestAnimationFrame(() => this.element.querySelector(`button:not([value=${theme}])`)?.focus())
  }
}
