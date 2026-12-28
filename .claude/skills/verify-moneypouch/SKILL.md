---
name: verify-moneypouch
description: Drive the MoneyPouch Rails web app headless the way a user does. Boot on a chosen port, sign in as the seeded demo user, type, press keys, click, upload or drop a file, wait for a render, screenshot, record video, time keypress-to-paint, resize, switch theme and time zone, restart the server under the page, and run read-only queries, one command each. Use to prove any UI behavior in this repo, including the ⌘K palette and the composer's preview, add, undo, completion, category list, and calendar.
---

# verify-moneypouch

MoneyPouch is a Rails 8 app (SQLite, importmap, Tailwind). Its surface is a web UI. One script, `mp.mjs`, drives it through a headless Chrome over the DevTools protocol. It needs only Node 22+ (built-in `WebSocket`, `fetch`), Ruby, and a Chrome or Chromium binary. It has no npm dependencies.

Run everything from the repo root:

```
M=.claude/skills/verify-moneypouch/mp.mjs
```

Every command except `boot` and `query` takes `--port N`. With exactly one instance running the port is implied. An unknown option exits 1. In zsh an unquoted `$P` holding `--port 3101` is passed as one word, so use an array, `P=(--port 3101)`.

## Launch

```
$M boot --port 3101
```

Prints `http://localhost:3101/ port=3101 user=demo` once the app is signed in on the Overview. Without `--port`, `boot` reuses the single running instance, or takes the first free port from 3100 when none runs. With several running it asks for `--port`. Concurrent boots in one checkout serialize on `tmp/verify/setup.lock`.

`boot` is idempotent. A second call on the same port reuses the server and browser and prints the same URL. Two ports run side by side (separate server, separate Chrome profile). Both share the one development SQLite database, so writes from one show in the other.

What it does, in order: builds Tailwind when `app/assets/builds/tailwind.css` is missing or older than any file under `app/` (so a pull that changed views or CSS never runs on stale styles), `bin/rails db:prepare`, `bin/rails db:seed` (creates `demo` or resets its password to the seeded one), starts `bin/rails server` detached on the port, waits for `/up` to return 200, starts headless Chrome, signs in through the real form. It does not use `bin/dev`: foreman exits without a TTY because the Tailwind watcher dies. `.claude/launch.json` still runs `bin/dev` for humans.

A fresh clone needs only `bin/setup --skip-server` first (installs gems, prepares the database). Then `boot` works with no other step.

Per-instance state lives in `tmp/verify/<port>/` (gitignored): `state.json`, `server.log`, `chrome.log`, `holder.log`, the Chrome profile.

## Doctor

```
$M doctor --port 3101
```

Prints JSON with `serverAlive`, `chromeAlive`, `holderAlive`, `up` (the `/up` status), the current `url`, `mode`, `theme`, the recorded `viewport`, the live `inner` size, the emulated `timezone` and `platform`, and the mp4 path being `recording`, if any. Exit 1 when the server or Chrome is down, `/up` is not 200, the viewport holder is dead, or `inner` differs from `viewport`. Run it first whenever a drive behaves oddly. A port that is busy with a process this skill did not start makes `boot` refuse with an error instead of attaching.

## Drive

| Action | Command |
| --- | --- |
| Type into a field | `$M type '[aria-label="Add"]' 'coffee 5.50' --port N` (add `--clear` to replace). Exits 1 when the element cannot take focus, for example the composer field while the palette is closed. Types key by key, so keydown handlers fire. Prints the field value. A second `type` appends at the caret, so type word by word and screenshot between words. `--delay 90` spaces the keys for a video. |
| Paste | `$M paste '#simplefin_access_setup_token' 'aHR0cHM6…' --port N` copies the text through the browser's own clipboard (a native copy from a scratch field), focuses the element, and presses Meta+V, so the element sees a real `paste` and an `input` with `inputType` `insertFromPaste`. It inserts at the caret, so it adds to text already in the field: clear it first with `$M js 'document.querySelector("#simplefin_access_setup_token").select()' --port N` and `$M key Backspace --port N`. Prints the field value. |
| Upload a file | `$M upload 'input[type=file]' test/fixtures/files/imports/personal.csv --port N` sets the file input's file through the DevTools `DOM.setFileInputFiles`, as the picker does, so the page sees `input` and `change`. It waits for the page to settle and prints the URL, so an input that submits on change prints where the submission landed. |
| Drop a file | `$M drop 'main form label' test/fixtures/files/imports/history.xlsx --port N` drags the file in from outside the page and drops it on the element's center (`Input.dispatchDragEvent` with the file), the way a file dragged from Finder lands. Prints the URL after the page settles. |
| Press keys | `$M key Enter --port N`. Also `Escape`, `Tab`, `ArrowDown`, `PageUp`, `Backspace`, a single character, `Meta+z`, `Ctrl+z`, `Shift+Tab`. Several keys in one call go back to back, under 1 ms apart: `$M key Enter Enter Enter` is a triple press, `$M key ArrowLeft ArrowLeft ArrowUp Tab` a sequence. |
| Wait for a render | `$M wait 'turbo-frame#voucher' --text 'Type an amount' --port N` polls every 50 ms until an element matches the selector and contains the text, then prints its text. `--gone` waits until nothing matches. `--timeout 5000` is the default; a timeout exits 1. Wait before every `shot` that follows a server round trip, because `type` and `key` return before the response paints. |
| Click | `$M click 'button[data-mode="dark"]' --port N` clicks where a user would, at the element's center, after scrolling it into view and waiting two frames so an anchored menu has caught up. When another element is on top there, such as an open `dialog#palette` or the release notes, it exits 1 and names that element instead of clicking it. Add `--covered` to click there anyway, which is how to tap a dialog's scrim on purpose: `$M click aside --covered --port N` while the palette is open. |
| Hover | `$M hover '#transaction_12 p.font-amount' --port N` moves the mouse to the element's center and leaves it there, so `:hover` and `group-hover:` styles show in the next `shot` until another command moves the mouse. A `click` on an element that only shows on hover needs a `hover` on its row first. |
| Screenshot | `$M shot /tmp/x/overview.png --port N` (`--scale 2` for a sharp image at twice the CSS pixels, `--full` for the whole page; it fires page resize events while it captures, so take full-page shots last when a lane watches resize events or popovers) |
| Resize viewport | `$M resize 375 812 --port N`. A small detached holder process per instance keeps the emulated viewport applied between commands, so the page does not see a resize until the next `resize`. Chrome headless cannot shrink its window below 500 px, which is why emulation is used. Prints `scrollWidth`; equal to the width means no horizontal scroll. |
| Switch mode or theme | `$M mode dark --port N`, `$M theme moss --port N`. Real mouse click on the Settings page button or swatch, going to `/settings` first when it is not on the page. Waits for `html[data-mode]` or `html[data-theme]` on the page and in a fresh `/settings` render (so saved on the user), and fails if the button is missing. |
| Navigate | `$M goto /session/new --port N` |
| Sign in or out | `$M signin demo wrong --port N`, `$M signout --port N`. `signin` does nothing while the page is signed in, so `signout` first. It opens `/` before the form, so it always lands on the Overview and drops any page the app meant to return to. `signout` sends `DELETE /session` with `fetch`, not the Settings button. |
| Page text | `$M text '#alert' --port N` |
| Run JS | `$M js 'document.documentElement.dataset.theme' --port N` |
| Read-only query | `$M query 'Transaction.count'` |
| Restart the server under the page | `$M server stop --port N` kills only the Rails server; Chrome, the page, the field text, and focus stay. Requests now fail as they would on a dropped server. `$M server start --port N` starts it again and waits for `/up` without touching the page. |
| Browser time zone | `$M zone Pacific/Kiritimati --port N`, then `$M goto / --port N` so the page reads it on load. The holder keeps the override between commands. `$M zone off` returns to the host zone. `doctor` prints it. This changes what the browser reports, the real path, so prefer it over writing a cookie with `js`. |
| Browser platform | `$M platform windows --port N`, then `$M goto / --port N` so the server reads it. Sends a Windows, Mac (`mac`), or Linux (`linux`) user agent and `navigator.platform`, so shortcut chips render as `Ctrl K` or `⌘K`. The holder keeps the override between commands. `$M platform off` returns to the host's own. `doctor` prints it. |
| Video | `$M record start /tmp/x/review.mp4 --port N`, drive, `$M record stop --port N`. Prints the path, length, and frame count. A detached recorder screencasts the page at the viewport size, and `stop` encodes 30 fps H.264 with `ffmpeg` (must be on PATH). Frames arrive only when the page changes, and the encoder holds each one until the next, so wall time is kept. |
| Keypress-to-paint latency | `$M latency a --end turbo:frame-render --log /tmp/x/lat.jsonl --port N` presses the key and prints ms from its `keydown` timestamp to the first paint after the named event fires on the document (any bubbling event: `turbo:frame-render`, `turbo:morph`, `turbo:render`). `--end paint` measures to the next paint with no event, for client-only UI such as a menu or calendar. It first waits until the event has been quiet for 250 ms, so a late render from an earlier key is not counted. A sample with no event in 5 s logs `null` and exits 1. `$M latency --report /tmp/x/lat.jsonl` prints `{"n","timeouts","p50","p95","max"}`. |

Common handles: the sidebar's Add button `aside button[data-dialog-opener-id-param=palette]` and `dialog#palette` (open it with `key Meta+k` before typing on any page with the sidebar), composer input `[aria-label="Add"]`, preview frame `turbo-frame#voucher`, popup `#composer-popup`, toast `[data-controller="toast"]` with Undo `[data-palette-target="undo"]`, mode buttons `button[data-mode="light"|"dark"]`, theme swatches `button[data-theme="moss"]` (one per theme), sign-in fields `#username` and `#password`, flash `#alert` and `#notice`, the Import page's file input `input[type=file]`. The full import list is in [features/import.md](features/import.md). The full composer list is in [features/composer.md](features/composer.md).

`query` evaluates the Ruby expression in `bin/rails runner` after reopening the database with SQLite `readonly: true`. `User.delete_all` and every other write fails with `SQLite3::ReadOnlyException`. The guard is the database connection, not a Ruby sandbox: `File.write` and `system` still run, so treat the expression as trusted input. It talks to the development database, so it needs no running instance.

The sign-in form is rate limited to 10 attempts per 3 minutes per client. A wrong-password drive costs one attempt.

## Evidence

- Screenshot every claim to a path you choose, for example `/tmp/<task>/owner/<slug>.png`, and look at the image. Evidence is the screenshot plus a number or string read back from the page (`type` prints the field value, `resize` prints `scrollWidth`, `theme` prints the attribute) plus `query` output for side effects.
- Drive the real path: `type` and `key` produce real key events, `click` real mouse events, sign-in uses the real form. Do not set values with `js` and call it typed.
- A key reaching the page is visible in the page, not in `log/development.log`, because key events are client side. Install a listener with `js` and read it back, or assert the visible result. Server requests an action triggers do show in `tmp/verify/<port>/server.log` and `log/development.log`.
- For a review video, `record start` before the first action and `record stop` after the last. Use `type --delay 90` so typing reads at human speed. Look at a frame or two (`ffmpeg -ss 2 -i x.mp4 -frames:v 1 f.png`) before posting it.
- For a perf budget, collect at least 20 samples with `latency --log`, report the `--report` line, and note the data size (`$M query 'Transaction.count'`). Timing is read from the page clock, so the cost of starting each `mp.mjs` process does not enter the number.
- The viewport holder accepts every `alert`, `confirm`, and `prompt` dialog at once and appends it to `tmp/verify/<port>/dialogs.log`, so a `data-turbo-confirm` button proceeds as if the user pressed OK. Read that log to prove a dialog appeared.
- The browser console is not exposed. Read errors from `server.log`, or `js` with `window.onerror` capture installed before the action.

## Cleanup

```
$M stop --port 3101
```

Stops that instance's viewport holder, Chrome and Rails server by recorded pid and deletes `tmp/verify/<port>/` and `tmp/pids/verify-<port>.pid`. It never kills by name. A recording still running is finalized to its mp4 first. Screenshots, videos, and latency logs you saved outside `tmp/verify/` survive. The development database and the `demo` user stay.

## Two checkouts side by side

A regression lane compares trunk with a branch head. Run trunk from its own worktree, which has its own `storage/development.sqlite3` and `tmp/verify/`, on a different port:

```
git worktree add ../moneypouch-trunk origin/main
(cd ../moneypouch-trunk && bin/setup --skip-server && bin/rails "dev:transactions[100]")
../moneypouch-trunk/.claude/skills/verify-moneypouch/mp.mjs boot --port 3201
```

Drive each checkout with its own `mp.mjs`, since `mp.mjs` finds the app from its own location. A trunk older than a command (for example `wait` or `latency`) will not have it; use `js` and `shot` there. When done, `stop` the trunk port and `git worktree remove ../moneypouch-trunk`.

## Gotchas

- `bin/dev` and the plain `bin/rails server` both want `tmp/pids/server.pid`. `boot` uses `tmp/pids/verify-<port>.pid` so it can coexist with a human's `bin/dev` on 3000.
- Set `MP_CHROME` to a Chrome or Chromium binary when none is found in the default macOS and Linux locations.
- The Tailwind CSS is not watched. `boot` and `server start` rebuild it when a file under `app/` is newer than the build, but a running server keeps what it has. After editing views with new utility classes, run `bin/rails tailwindcss:build` and reload with `goto`.
- Chrome starts with `--blink-settings` for a mouse (`(hover: hover)`, `(pointer: fine)`) at every viewport, because headless Chrome on Linux reports no pointer and Tailwind's `hover:` and `group-hover:` variants would never apply. `resize` does not emulate touch, so `pointer-coarse:` styles never show in a drive.
- Clicking a theme button submits a form and reloads the page, so the composer field empties. Set the theme before typing.
- A hung or failed `boot`: read `tmp/verify/<port>/server.log` and `chrome.log`.
- After a version bump the `demo` user's `seen_version` is behind `version.txt`, so the first page opens the release notes modal and `click` exits 1 with `covered by dialog[data-controller=release-notes]`. Close it once with `$M click 'dialog[open] button[data-action="release-notes#close"]' --port N`. See [features/release-notes.md](features/release-notes.md).

Feature map: [features/README.md](features/README.md).
