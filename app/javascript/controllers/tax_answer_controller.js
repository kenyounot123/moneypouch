import { Controller } from "@hotwired/stimulus"

const STEPS = { ArrowDown: 1, ArrowUp: -1, ArrowLeft: 0, ArrowRight: 0 }

export default class extends Controller {
  static targets = ["menu", "form", "choice"]

  open({ currentTarget: button, params: { url, choice } }) {
    const menu = this.menuTarget
    if (this.button === button && menu.matches(":popover-open")) return

    menu.hidePopover()
    this.button?.style.removeProperty("anchor-name")
    this.button = button
    button.style.setProperty("anchor-name", "--tax-menu")
    button.after(menu)
    this.formTarget.action = url
    for (const target of this.choiceTargets) target.ariaPressed = target.value === String(choice)
  }

  focus({ newState }) {
    if (newState !== "open") return

    const current = this.choiceTargets.find((choice) => choice.ariaPressed === "true") ?? this.choiceTargets[0]
    current.focus()
  }

  step(event) {
    if (!(event.key in STEPS)) return

    event.preventDefault()
    const items = [...this.menuTarget.querySelectorAll("button, a")]
    items.at((items.indexOf(document.activeElement) + STEPS[event.key]) % items.length).focus()
  }

  choose({ currentTarget, detail }) {
    currentTarget.form.elements._method.value = currentTarget.ariaPressed === "true" ? "delete" : "patch"
    if (detail > 0) document.activeElement.blur()
  }

  pick({ currentTarget: select }) {
    select.form.elements._method.value = select.selectedOptions[0].dataset.clears ? "delete" : "patch"
    select.form.requestSubmit()
  }

  close() {
    this.menuTarget.hidePopover()
  }
}
