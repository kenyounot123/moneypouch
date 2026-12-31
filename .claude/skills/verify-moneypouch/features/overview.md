# Overview

## Sub-features

What a user sees and what to select. What counts as spending or income lives in `app/models/transaction.rb`, `app/models/spending.rb`, and `app/models/summary.rb`, and their tests cover it.

- `Add` in the sidebar, or in the top bar below `md`, and ⌘K or Ctrl+K open the composer in `dialog#palette`, see [composer.md](composer.md), Q6.
- Header: the sync status and button at the top right (see [bank-sync.md](bank-sync.md), Sync control). Columns from `@2xl` of `main`: Where it went, the chart, and Coming up on the left, the rest on the right. Stacked, the order is Get started, Where it went, Recent, chart, Coming up.
- Check-in card: `section[aria-labelledby=check-in-heading]`, above `turbo-frame#spending`, so Week, Month, and Year leave it alone and do not work it out again. `December is ready to look back on`, `Your net was +$1,542.76. 3 things worth a look.` (`Nothing left to look at.` at zero), a sentence naming accounts that have not sent the month, and `Look at December`, which reads `Pick up where you left off` once a finding is answered. No gold. It shows only for last month, with two full months of history, a transaction in last month, and last month not done (`CheckIn.ready_for`). See [check-in.md](check-in.md).
- Period: `nav[aria-label=Period]` (`/?period=week|month|year`) swaps `turbo-frame#spending` and pushes history, so Back and Forward restore the period and the composer keeps its text and focus. The current link carries `aria-current=true`.
- Spent total: `Spent this week`, `Spent in October`, or `Spent in 2026`, then the day strip and `Day N of M`, with days through today slate and the rest pale.
- Gold (`bg-highlight`) on the Overview is only for what needs the user: the need-a-category pill and the dots on rows that need a category. The one exception is the row just added, whose dot is labelled `Just added` until the next page load when it has a category.
- Where it went: categories largest first, with the period's dates on the right. The first bar is `bg-data-strong`, the others `bg-data`. A category that only got money back is left out but still lowers the total. With no spending it reads `Nothing spent this month.`
- Chart header (`[data-field=readout]`): the readout on the left, `nav[aria-label=Chart]` (`Spending | Summary`) on the right. At rest it names the `data-active` column. Hovering a column (or focusing a link) moves `data-active` there and rewrites the readout; leaving restores it. The chart must not move on hover: the `Net` line keeps its height when hidden.
- Axis: a gridline per tick with a short label on the right (`$0`, `$2.5k`, `$1.2M`).
- Spending chart: a column per day (week, month) or month (year), all `bg-data-soft` except the active one, `bg-data-strong`. The readout reads `Spent today`, `Spent on Oct 3`, or `Spent in October`. Future columns are empty with no hover.
- Summary chart (`chart=summary`): the current period and the five before it, each a link with a green income bar (`bg-income`) and a slate spent bar (`bg-data`). The current one is at `opacity-50` with `present` under its label. The readout reads `Income`, `Spent`, and `Net +$3,913` in `text-success` only when the net is positive. A period that spent more than came in has no net line, no red, and no minus.
- Focus (`chart=summary&focus=YYYY-MM-DD`): the readout rests on that period, its column is `aria-current=true` with the level-3 background, and the other columns dim to `opacity-40`. Below the chart are the period's name and an `Income` and a `Spent` flow: a total, a stacked bar scaled against the larger flow, and the top 2 plus `N more`. An empty period reads `Nothing spent.` Clicking the focused column clears the focus.
- Links keep the rest of the URL: Week, Month, and Year keep `chart`, the chart toggle keeps `period`, and both drop `focus`.
- Recent: up to 7 kept transactions, newest first. The row just added and the row just categorized always keep a place, then rows that need a category, whatever their age or source, then the newest others. A row that needs a category has an empty `Category` field. The heading has the pill `N need a category` (`/transactions?q=%3F`, hidden at zero, counting every row that needs one) and `Show all`. Under the list are `From your bank` and `N possible duplicates` when the review has them. Money in reads `+$…` in `text-success`; transfers and excluded rows are dimmed. A paired transfer reads `Transfer to <full account name>` on the money-out half and `Transfer from <full account name>` on the money-in half, and truncates to one line, so a long name never reaches the row's name or amount. To see it, pair two bank rows in different accounts with long names. Empty, it reads `No transactions yet.` and, once Get started is hidden or done, lists `By hand` (`Add`, opens `dialog#palette`), `From a file` (`Import`), and `From your bank` (`Connect`).
- Coming up: under the chart, the next three recurring charges by next expected date, each with its name, `Usually on the 1st`, and amount. `Show all` goes to `/trends`. Hidden with no recurring charge (see [trends.md](trends.md)).
- Excluded rows, and rows in an excluded category (see [categories.md](categories.md)), stay listed with an `Excluded` tag and a dimmed name and amount, and leave every total.
- Notes, on every `transactions/_transaction` row: the note sits on its own line under the name, with a pencil, truncated. A row with no note shows `button[aria-label="Add a note"]` only while the row is hovered or holds focus, so run `mp.mjs hover '<row> p.font-amount'` first. Clicking either swaps in `input[aria-label=Note]`. Enter or blur saves, blank clears, and Escape closes and refocuses.
- An add or undo from the composer keeps the period and updates the total, bars, and Recent in place. Every other open Overview of the same user follows within a moment, each on its own period.
- Get started: `section#get_started` heads the right column, or comes first where the columns stack (under `@2xl` of `main`), until the user hides it or finishes. It has `N of 3`, `Hide`, and three steps that check themselves: `Add a transaction` (its `Add` opens `dialog#palette`), `Give it a category`, and `Bring in your history` (`Import a file`, `Connect a bank`, or `Not available in the demo`). `Help` at the end opens the drawer.
- The sync control, the review links, and the missing-account notice are in [bank-sync.md](bank-sync.md), the sidebar in [sidebar.md](sidebar.md), Help in [help.md](help.md).

## How to get to it (user POV)

Sign in. `/` is the Overview.

## Driving it with mp.mjs

- `mp.mjs key Meta+k --port N` opens the palette. Then `mp.mjs type '[aria-label="Add"]' hello --port N` prints `"hello"`, the field value.
- `mp.mjs key Enter --port N` presses Enter in the focused field.
- `mp.mjs shot <path>.png --port N`, then read the image.
- `mp.mjs resize 375 812 --port N` prints `scrollWidth=375` when the page has no horizontal scroll.
- Get started: sign in as a new account (`/account/new` after Open registration, or `bin/rails runner 'User.create!(username: "newcomer", password: "a long password")'` and `mp.mjs signin newcomer 'a long password'`), then `mp.mjs goto / --port N`, `mp.mjs text '#get_started' --port N`. Add `tea 3` and the first step checks. `mp.mjs click '#get_started button' --port N` hides it, and `mp.mjs query 'User.find_by!(username: "newcomer").get_started_hidden'` reads `true`. Delete the account with `bin/rails runner` when done.
- `mp.mjs query 'Transaction.count'` reads the stored count.
- Chart readout: `goto '/?chart=summary'`, then `text '[data-field=readout]'` reads `<this month> (present)`, `Income`, `Spent`, their amounts, and `Net +…` when it is positive. `hover 'a[aria-label^="Sep"]'` switches it to September; `hover aside` puts it back. On `goto '/?period=year'`, `hover '[data-chart-target=column]:nth-child(9)'` reads `Spent in September` and its amount.
- Gold check: `js '[...document.querySelectorAll("turbo-frame#spending .bg-highlight")].map(e => e.closest("li")?.id || e.parentElement.parentElement.textContent.trim().split("\n")[0])'` lists only `transaction_N` rows that need a category (their dots), plus the row just added right after an add. The day strip and the chart's today column never appear.

## Gotchas

- The dev server does not rebuild Tailwind. After adding a class, run `bin/rails tailwindcss:build` before a `shot`, or the new utility is missing.
- A refund lowers spending only when it sits in a spending category. Money in with no category counts as income.
- The period starts from `Date.current` in the browser's zone (the `time_zone` cookie). `time_zone_controller.js` writes the cookie after the page loads, so the server reads a new zone one request late. After `mp.mjs zone`, run `goto` twice before you read `Day N of M`. Check a number with `query` and the same `Date`.
- A future-dated row, such as rent typed for the 31st, counts toward the total and draws its bar.
- `bin/rails "dev:transactions[N]"` dates rows from the server's `Date.current` (UTC), so in a zone behind UTC the newest rows can land on tomorrow.
- Driving the live refresh needs two pages on one server, because the development cable adapter is in-process. Boot a second instance, then send its page to the first server with `mp.mjs js 'location.href = "http://localhost:<first port>/"' --port <second>`. Cookies ignore the port, so it stays signed in. `turbo-cable-stream-source[connected]` shows the subscription is live. `insert_all`, as in `dev:transactions`, skips callbacks and broadcasts nothing.
- Handles: `turbo-frame#spending`, the chart toggle `nav[aria-label=Chart] a`, a summary column `a[href*="focus=2026-09-01"]`, the readout `[data-field=readout]` with `[data-chart-target=heading]` and `[data-chart-target=spent]` (plus `income` and `net` on the summary chart), a spending column `[data-chart-target=column]`, an axis label `[data-field=tick]`, the total `turbo-frame#spending p.text-display`, the toggle `nav[aria-label=Period] a[href="/?period=week"]`.
- A link inside `turbo-frame#spending` that leaves the Overview needs `data-turbo-frame="_top"`, or Turbo looks for the frame on the next page and shows "Content missing".
- Typing in the composer field renders the preview through `GET /voucher`. Wait on the frame text before a `shot`.
