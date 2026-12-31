# Keyboard shortcuts

## Sub-features

- `shortcuts_controller.js` sits on `<body>` of every signed-in page (`body[data-controller=shortcuts][data-action="keydown@window->shortcuts#press"]`). It owns the plain keys in its `KEYMAP`: `/` is `search`, `?` is `showHelp`, `ArrowLeft` is `previousMonth`, `ArrowRight` is `nextMonth`. Shortcuts with a modifier stay with their owners: ⌘K and ⌘Z in `palette_controller.js`, ⌘B in `sidebar_controller.js`.
- A key does nothing while Meta, Ctrl, or Alt is held, during IME composition, on a repeat, when another handler already prevented it, when the target is in an `input`, `textarea`, `select`, or `[contenteditable]`, or while any `dialog[open]` exists (the ⌘K palette, the edit sheet, the phone sidebar). The arrows also do nothing with Shift. `/` and `?` allow Shift, because `?` needs it and some layouts need it for `/`.
- `/`: on the ledger it focuses `[aria-label="Search transactions"]` and prevents the default, so Firefox's Quick Find does not open. On any other signed-in page it visits `data-shortcuts-transactions-url-value` (`/transactions`), and the field takes focus once the ledger renders.
- `?`: `showHelp` clicks the first visible `[data-help-target=opener]`, which opens the Help drawer, or closes the aside when it is open (see [help.md](help.md)). It does nothing on the Help page, where the Help link is not an opener. `showShortcuts` is the click behind `Keyboard shortcuts` in the Help footer and the `See every shortcut` topic (`data-action="shortcuts#showShortcuts"`): it fires `shortcuts:show`, which closes the Help sheet, then calls `showModal()` on `dialog#shortcuts`, the cheat sheet. See the next item.
- Cheat sheet: `app/views/shared/_shortcuts.html.erb`, rendered once by `_sidebar.html.erb` beside the palette, so every page with the sidebar has it. Its rows come from `ShortcutsHelper#shortcut_columns`, two columns of groups (Anywhere and Searching, then Adding a transaction and Editing a note or category), each group a list of `[action, keys]`. Each key is a `kbd`. Modifier keys read `⌘K` on a Mac and `Ctrl K` elsewhere (`shortcut`), and Backspace reads `Delete` on a Mac (`mac?`). The columns sit side by side from `md` (`md:grid-cols-2`) and stack below it. It is 720px wide, centered on the window, over the `scrim` backdrop, and closes on Esc, a click on the scrim (`sheet#dismiss`), or the close button. On open, focus lands on the content wrapper (`tabindex=-1 autofocus`), not the close button, so no focus ring shows. Add a row there whenever a key is added anywhere. `?` reads `Open Help`.
- Arrows: click the first visible `[data-shortcuts-target=previousMonth]` or `[data-shortcuts-target=nextMonth]`, the phone or desktop copy of the month step. See [transactions.md](transactions.md) and [check-in.md](check-in.md).
- The categorize chain needs no new key. See [transactions.md](transactions.md).
- Settings, Keyboard section: `Single-key shortcuts`, with `Press / to search transactions and ? to open Help. Arrows always step months.` under it, and an `On`/`Off` pair of `button_to` forms to `PATCH /shortcuts` (`on=true|false`, `ShortcutsController`, `User#use_single_key_shortcuts`). The saved choice is `button[aria-pressed=true]`. The column is `users.single_key_shortcuts`, default true. It is the WCAG 2.1.4 switch for character-key shortcuts, so it gates `/` and `?` only, never the arrows.
- Settings, Keyboard section: `All shortcuts` with a `Show shortcuts` button (`button[data-dialog-opener-id-param=shortcuts]`, `aria-haspopup=dialog`, no `aria-keyshortcuts`) that opens the cheat sheet. The row is hidden on a coarse pointer.
- Off: `body[data-shortcuts-single-key-value=false]`, `/` and `?` do nothing anywhere, the search field has no `aria-keyshortcuts` and no `/` chip, and the cheat sheet leaves out its `/` and `Open Help` rows, and the Help link in the sidebar has no `?` chip and no `aria-keyshortcuts`.

## How to get to it (user POV)

Press `/` on any page, or the arrow keys on the Transactions page. Press `?` on any page to open Help, and Keyboard shortcuts at the foot of Help, or Show shortcuts in Settings under Keyboard, to see every shortcut. The switch is in Settings under Keyboard.

## Driving it with mp.mjs

- `/` from elsewhere: `$M goto /`, `$M key /`, then read `[location.pathname, document.activeElement.getAttribute("aria-label")]`, expecting `/transactions` and `Search transactions`.
- `/` stays text in a field: `$M key Meta+k`, `$M type '[aria-label="Add"]' 'tea /'`, and the value keeps the slash with the palette still open. On the ledger a second `$M key /` after the first types `/` into the search field.
- Help: `$M goto /transactions`, `$M key '?'`, then `$M js 'document.documentElement.dataset.help'` reads `open` at `xl` and wider; below `xl` `$M js 'document.querySelector("dialog[aria-label=Help]").open'` reads `true`. A second `?` closes the aside.
- Cheat sheet: from Help, `$M click 'aside#help-aside button[data-action="shortcuts#showShortcuts"]'`, then `$M js 'document.getElementById("shortcuts").open'` reads `true`. `$M key Escape` closes it. From Settings, `$M click 'main button[data-dialog-opener-id-param=shortcuts]'`.
- Arrows: `$M goto '/transactions?month=2026-09'`, `$M key ArrowLeft`, then `location.search` reads `?month=2026-08`.
- Switch: `$M goto /settings`, `$M click 'form[action="/shortcuts"] button:not([aria-pressed=true])'`, `$M wait 'form[action="/shortcuts"] button[aria-pressed=true]' --text Off`.

## Gotchas

- `mp.mjs key` sends no repeat, so holding an arrow is not covered by a drive. A held arrow is ignored by design.
- Headless Chrome reports a fine pointer, so the `/` chip shows in a drive at widths where a phone would hide it with `pointer-coarse:hidden`.
