import { Controller } from "@hotwired/stimulus"
import { Pointer } from "helpers/pointer"
import { addDays, addMonths, calendarMarkup, dateFragment, dateWord, dayId, earlier, isoDay, parseDay } from "controllers/composer/calendar"

const KEYMAP = {
  none: {
    Tab: "complete",
  },
  list: {
    ArrowDown: "nextOption",
    ArrowUp: "previousOption",
    Tab: "pickOption",
    Enter: "pickOptionOrAdd",
    Escape: "dismiss",
  },
  calendar: {
    ArrowLeft: "previousDay",
    ArrowRight: "nextDay",
    ArrowUp: "previousWeek",
    ArrowDown: "nextWeek",
    PageUp: "previousMonth",
    PageDown: "nextMonth",
    "Shift+PageUp": "previousYear",
    "Shift+PageDown": "nextYear",
    Tab: "pickCursor",
    Enter: "pickCursor",
    Escape: "dismiss",
  },
  typedDate: {
    ArrowUp: "previousWeek",
    ArrowDown: "nextWeek",
    PageUp: "previousMonth",
    PageDown: "nextMonth",
    "Shift+PageUp": "previousYear",
    "Shift+PageDown": "nextYear",
    Tab: "completeOrPickTyped",
    Enter: "pickTypedOrAdd",
    Escape: "dismiss",
  },
}

const HINT = { kind: "hint" }
const OPTION = "popup-option"
const DATE_WORDS = ["today", "yesterday", "monday", "tuesday", "wednesday", "thursday", "friday", "saturday", "sunday"]
const TAB_HINT = "ml-2 inline-block rounded-sm border border-primary bg-level-2 px-1.5 align-middle font-mono text-xs leading-4 text-secondary"
const MARKS = {
  amount: "text-amount",
  money_in: "text-success",
  date: "text-date",
  category: "text-category",
  tax_label: "text-tax",
}
const POPUP_SIZES = {
  list: ["w-56", "popup-visible-options"],
  calendar: ["w-[264px]"],
}

export default class extends Controller {
  static targets = ["field", "mirror", "row", "popup", "failure"]
  static values = { voucherUrl: String, categories: Array, taxLabels: Array, today: String }

  initialize() {
    this.pointer = new Pointer()
  }

  connect() {
    this.popup = null
    this.sync()
  }

  sync() {
    this.dismissed = null
    this.drawn = null
    this.update()
    this.url = this.previewUrl()
  }

  refresh() {
    this.update()
    const url = this.previewUrl()
    if (url === this.url) return
    this.url = url
    this.frame.src = url
  }

  rowTargetConnected() {
    this.paintMirror()
  }

  update() {
    this.popup = this.nextPopup()
    this.render()
    this.paintMirror()
  }

  paintMirror() {
    const field = this.fieldTarget
    const row = this.hasRowTarget ? this.rowTarget.dataset : {}
    const pieces = []
    let at = 0
    for (const [kind, start, end] of currentMarks(JSON.parse(row.marks ?? "[]"), row.shorthand ?? "", field.value)) {
      pieces.push(field.value.slice(at, start), mark(MARKS[kind], field.value.slice(start, end)))
      at = end
    }
    pieces.push(field.value.slice(at))
    const rest = this.dayCompletion()?.rest ?? this.nameCompletion()?.slice(field.value.trimStart().length)
    if (rest && document.activeElement === field) pieces.push(mark("text-tertiary", rest), mark(TAB_HINT, "Tab"))
    this.mirrorTarget.replaceChildren(mark("", ...pieces))
    this.mirrorTarget.style.translate = `${-field.scrollLeft}px 0`
  }

  keydown(event) {
    const keys = KEYMAP[this.keymap]
    const name = keyName(event)
    const action = keys[name] ?? (name.length === 1 ? keys.Printable : undefined)
    if (action && this[action](event) !== false) event.preventDefault()
  }

  press(event) {
    event.preventDefault()
    const target = event.target.closest("[data-index], [data-day], [data-months]")
    if (!target) return
    if (target.dataset.index) this.pick(this.popup.items[target.dataset.index])
    if (target.dataset.day && !target.disabled) this.pickDay(parseDay(target.dataset.day))
    if (target.dataset.months) this.moveCursor(addMonths(this.popup.cursor, Number(target.dataset.months)))
  }

  point(event) {
    const moved = this.pointer.moved(event)
    const target = moved && this.popup && this.popupTarget.contains(event.target) && event.target.closest("[data-index], [data-day]:not(:disabled)")
    if (!target) return
    if (target.dataset.index && Number(target.dataset.index) !== this.popup.index) {
      this.popup.index = Number(target.dataset.index)
      this.refresh()
    }
    if (target.dataset.day && target.dataset.day !== isoDay(this.popup.cursor)) this.moveCursor(parseDay(target.dataset.day))
  }

  finish({ detail: { success, fetchResponse } }) {
    if (success || fetchResponse?.contentType?.startsWith("text/vnd.turbo-stream.html")) return
    this.forgetFailure()
    this.frame.prepend(this.failureTarget.content.cloneNode(true))
  }

  forgetFailure() {
    this.frame.querySelector("[data-failure]")?.remove()
  }

  focus() {
    this.fieldTarget.focus()
  }

  clear() {
    this.fieldTarget.value = ""
    this.dismissed = null
    this.forgetFailure()
    this.refresh()
  }

  complete() {
    const day = this.dayCompletion()
    if (day) return this.replaceWord(day.word, `@${day.name}`)
    const completion = this.nameCompletion()
    if (!completion) return false
    this.fieldTarget.value = `${completion} `
    this.refresh()
  }

  nameCompletion() {
    const row = this.hasRowTarget ? this.rowTarget.dataset : {}
    if (row.shorthand === this.fieldTarget.value && this.caretAtEnd) return row.completion
  }

  dayCompletion() {
    const word = this.caretAtEnd ? this.caretWord() : null
    const typed = word?.text.match(/^@([a-z]+)$/i)?.[1].toLowerCase()
    const name = typed && DATE_WORDS.find((name) => name.startsWith(typed) && name !== typed)
    if (name) return { word, name, rest: name.slice(typed.length) }
  }

  nextOption() {
    this.popup.index = (this.popup.index + 1) % this.popup.items.length
    this.refresh()
  }

  previousOption() {
    this.popup.index = (this.popup.index + this.popup.items.length - 1) % this.popup.items.length
    this.refresh()
  }

  pickOption() {
    this.pick(this.popup.items[this.popup.index])
  }

  pick(item) {
    this.replaceWord(this.popup.word, item.token)
  }

  pickOptionOrAdd() {
    return this.optionTypedInFull() ? this.addAsTyped() : this.pickOption()
  }

  optionTypedInFull() {
    const { items, index, word } = this.popup
    return this.caretEnds(word) && items[index].token.toLowerCase() === word.text.toLowerCase()
  }

  completeOrPickTyped() {
    return this.dayCompletion() ? this.complete() : this.pickTyped()
  }

  pickTyped() {
    const { fragment, answeredFor, answer } = this.popup
    if (answeredFor === fragment && answer.on && answer.on <= this.max) return this.pickCursor()
    this.dismiss()
  }

  pickTypedOrAdd() {
    return this.dayTypedInFull() ? this.addAsTyped() : this.pickTyped()
  }

  dayTypedInFull() {
    const { word, fragment, answeredFor, answer, cursor } = this.popup
    if (!this.caretEnds(word)) return false
    if (answeredFor !== fragment) return DATE_WORDS.includes(fragment.toLowerCase())
    return answer.kind === "exact" && isoDay(answer.on) === isoDay(cursor)
  }

  addAsTyped() {
    this.replaceWord(this.popup.word, this.popup.word.text)
    return false
  }

  dismiss() {
    this.dismissed = wordKey(this.popup.word)
    this.refresh()
  }

  previousDay() {
    this.moveCursor(addDays(this.popup.cursor, -1))
  }

  nextDay() {
    this.moveCursor(addDays(this.popup.cursor, 1))
  }

  previousWeek() {
    this.moveCursor(addDays(this.popup.cursor, -7))
  }

  nextWeek() {
    this.moveCursor(addDays(this.popup.cursor, 7))
  }

  previousMonth() {
    this.moveCursor(addMonths(this.popup.cursor, -1))
  }

  nextMonth() {
    this.moveCursor(addMonths(this.popup.cursor, 1))
  }

  previousYear() {
    this.moveCursor(addMonths(this.popup.cursor, -12))
  }

  nextYear() {
    this.moveCursor(addMonths(this.popup.cursor, 12))
  }

  moveCursor(day) {
    this.popup.cursor = earlier(day, this.max)
    this.refresh()
  }

  pickCursor() {
    this.pickDay(this.popup.cursor)
  }

  pickDay(day) {
    this.replaceWord(this.popup.word, `@${dateWord(day, this.today)}`)
  }

  nextPopup() {
    const caret = this.caretWord()
    if (!caret) return null
    const date = caret.text.startsWith("#") ? null : dateFragment(this.fieldTarget.value.slice(0, caret.end))
    const word = date ?? caret
    if (wordKey(word) !== this.dismissed) this.dismissed = null
    if (this.dismissed) return null
    const previous = this.popup
    if (date) return this.calendarPopup(word, previous?.kind === "calendar" ? previous : null)
    const previousList = previous?.marker === word.text[0] ? previous : null
    if (word.text.startsWith("#")) return this.categoryPopup(word, previousList)
    if (word.text.startsWith("!")) return this.listPopup(word, this.taxLabelsValue, previousList)
    return null
  }

  categoryPopup(word, previous) {
    const typed = word.text.slice(1)
    const row = this.hasRowTarget ? this.rowTarget.dataset : {}
    const fresh = !typed && row.shorthand === this.fieldTarget.value
    const inferred = fresh ? row.inferredCategory ?? null : previous ? previous.inferred : row.inferredCategory
    const names = [inferred, ...this.categoriesValue.filter((name) => name !== inferred)].filter(Boolean)
    const items = names.map((name) => ({ name, token: `#${name}` }))
    if (typed && !names.some((name) => name.toLowerCase() === typed.toLowerCase())) items.push({ name: typed, token: word.text, isNew: true })
    const popup = this.listPopup(word, items, previous)
    return popup && { ...popup, inferred }
  }

  listPopup(word, items, previous) {
    const prefix = word.text.toLowerCase()
    const matches = items.filter((item) => item.token.toLowerCase().startsWith(prefix))
    if (!matches.length) return null

    const typedInFull = matches.findIndex((item) => !item.isNew && item.token.toLowerCase() === prefix)
    const index = previous?.word.text === word.text ? Math.min(previous.index, matches.length - 1) : Math.max(typedInFull, 0)
    return { kind: "list", marker: word.text[0], word, items: matches, index }
  }

  calendarPopup(word, previous) {
    const fragment = word.text.slice(1)
    const reply = this.calendarReply(fragment)
    let { cursor = this.today, answer = HINT, answeredFor = "" } = previous ?? {}
    if (!fragment) {
      answer = HINT
      answeredFor = fragment
    } else if (reply) {
      answer = readAim(reply.aim)
      if (answeredFor !== fragment && answer.on) cursor = earlier(answer.on, this.max)
      answeredFor = fragment
    }
    return { kind: "calendar", word, fragment, cursor, answer, answeredFor }
  }

  calendarReply(fragment) {
    const reply = this.hasRowTarget && this.rowTarget.dataset.calendar
    const parsed = reply && JSON.parse(reply)
    return parsed?.fragment === fragment ? parsed : null
  }

  render() {
    const drawn = popupKey(this.popup)
    if (drawn === this.drawn) return
    this.drawn = drawn

    const field = this.fieldTarget
    const popup = this.popupTarget
    field.setAttribute("aria-expanded", String(!!this.popup))
    popup.hidden = !this.popup
    if (!this.popup) {
      field.removeAttribute("aria-activedescendant")
      popup.removeAttribute("role")
      popup.replaceChildren()
      return
    }

    popup.classList.remove(...Object.values(POPUP_SIZES).flat())
    popup.classList.add(...POPUP_SIZES[this.popup.kind])
    const activeId = this.popup.kind === "list" ? this.renderList() : this.renderCalendar()
    field.setAttribute("aria-activedescendant", activeId)
    this.place(this.popup.word)
    document.getElementById(activeId)?.scrollIntoView({ block: "nearest" })
  }

  renderList() {
    const popup = this.popupTarget
    popup.setAttribute("role", "listbox")
    popup.replaceChildren(...this.popup.items.map((item, index) => this.option(item, index)))
    return `composer-option-${this.popup.index}`
  }

  option(item, index) {
    const selected = index === this.popup.index
    const option = document.createElement("div")
    option.id = `composer-option-${index}`
    option.dataset.index = index
    option.setAttribute("role", "option")
    option.setAttribute("aria-selected", String(selected))
    option.className = `${OPTION} ${selected ? "bg-level-3" : ""}`
    const label = document.createElement("span")
    if (item.isNew) {
      const name = document.createElement("span")
      name.className = "font-medium"
      name.textContent = item.name
      label.append("New category ", name)
    } else {
      label.textContent = item.name
    }
    option.append(label)
    return option
  }

  renderCalendar() {
    this.popupTarget.removeAttribute("role")
    this.popupTarget.innerHTML = calendarMarkup(this.popup.cursor, this.today, this.max, this.popup.answer)
    return dayId(this.popup.cursor)
  }

  place(word) {
    const probe = document.createElement("span")
    probe.className = "invisible absolute text-md whitespace-pre"
    probe.textContent = this.fieldTarget.value.slice(0, word.start)
    document.body.append(probe)
    const x = this.fieldTarget.getBoundingClientRect().left - this.element.getBoundingClientRect().left + probe.offsetWidth - this.fieldTarget.scrollLeft
    probe.remove()
    this.popupTarget.style.left = `${Math.max(0, Math.min(x - 8, this.element.clientWidth - this.popupTarget.offsetWidth))}px`
  }

  caretWord() {
    const field = this.fieldTarget
    if (document.activeElement !== field || field.selectionStart !== field.selectionEnd) return null
    const before = field.value.slice(0, field.selectionStart)
    const text = before.match(/\S*$/)[0]
    return { text, start: before.length - text.length, end: field.selectionStart }
  }

  caretEnds(word) {
    return !/^\S/.test(this.fieldTarget.value.slice(word.end))
  }

  replaceWord(word, text) {
    const field = this.fieldTarget
    const rest = field.value.slice(word.end).replace(/^\S*/, "").trimStart()
    field.value = `${field.value.slice(0, word.start)}${text} ${rest}`
    const caret = word.start + text.length + 1
    field.setSelectionRange(caret, caret)
    this.refresh()
  }

  previewUrl() {
    const params = new URLSearchParams({ shorthand: this.fieldTarget.value })
    if (!this.popup && this.caretAtEnd) params.set("complete", "1")
    if (this.popup?.fragment) params.set("calendar", this.popup.fragment)
    return `${this.voucherUrlValue}?${params}`
  }

  get keymap() {
    if (!this.popup) return "none"
    return this.popup.kind === "calendar" && this.popup.fragment ? "typedDate" : this.popup.kind
  }

  get caretAtEnd() {
    const { selectionStart, selectionEnd, value } = this.fieldTarget
    return selectionStart === value.length && selectionEnd === value.length
  }

  get today() {
    return parseDay(this.todayValue)
  }

  get max() {
    return this.today
  }

  get frame() {
    return this.element.querySelector("turbo-frame#voucher")
  }
}

function currentMarks(marks, shorthand, value) {
  return marks
    .filter(([, , end]) => unchangedThrough(end, shorthand, value))
    .map(([kind, start, end]) => [kind, start, isBareMarker(start, end) ? end : end + typedOnto(end, value).length])
}

function unchangedThrough(end, shorthand, value) {
  return value.slice(0, end) === shorthand.slice(0, end)
}

function isBareMarker(start, end) {
  return end - start === 1
}

function typedOnto(end, value) {
  return value.slice(end).match(/^\S*/)[0]
}

function mark(className, ...children) {
  const span = document.createElement("span")
  span.className = className
  span.append(...children)
  return span
}

function keyName(event) {
  const modifier = event.metaKey || event.ctrlKey ? "Mod+" : event.shiftKey && event.key.length > 1 ? "Shift+" : ""
  return modifier + event.key
}

function readAim(aim) {
  if (!aim) return { kind: "none" }
  return { kind: aim.exact ? "exact" : "partial", on: aim.on && parseDay(aim.on) }
}

function popupKey(popup) {
  if (!popup) return "none"
  const { kind, word, index, cursor, items, answer } = popup
  return [kind, wordKey(word), index, cursor && isoDay(cursor), items?.map((item) => item.name).join("\n"), answer?.kind, answer?.on && isoDay(answer.on)].join("|")
}

function wordKey(word) {
  return `${word.start}:${word.text}`
}
