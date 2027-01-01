# Check-in

## Sub-features

- `GET /check-in/YYYY-MM` (`CheckInsController#show`, `CheckIn` in `app/models/check_in.rb`) looks back on a finished month. Everything is worked out on each visit and nothing is saved. A month that is not over, a future one, and an unreadable one answer 404 (`Period.month` turns the last two into this month).
- `nav[aria-label=Breadcrumb]` reads `Overview` > `December`, and Overview stays marked in the sidebar. `<h1>` is `December check-in`, with the year when it is not this year (`December 2026 check-in`). `nav[aria-label=Month]` has `‹ Nov`, the shown month, and `Jan ›` when that month is over too. The arrow keys step the same links.
- `Net in December` over `[data-field=net]`, then `$X came in and $Y went out.` (the Overview's summary chart totals, `Summary`) and one of: `That's $505 more than you usually spend, mostly Pets.` (`less` when under, and `mostly` only when one category makes up at least half the difference, even one with nothing this month and so no row; Uncategorized is never named), `That's about what you usually spend.` (within $25), or `It takes two earlier months to know what's usual.` Usual is `Trends.usual` over the monthly totals of the six months before.
- A month with no income, no spending, and no category rows reads `Nothing came in or went out in December.` in place of the net.
- Under the totals, only when true: `Apple Card hasn't sent its December transactions yet, so these numbers may change.` (`BankAccount.behind` in `app/models/bank_account/reporting.rb`, several accounts joined in one sentence), and the link `1 possible duplicate may be counted twice` to `/simplefin/review?show=duplicates`. A duplicate counts in the month of its latest transaction, and later rows never change an earlier month's count. The demo shows no duplicate link.
- An account is named when it is synced, its bank is not disconnected, it starts on or before the month's last day, and it has not reported since the month ended, or its balance is dated in the month or earlier, or it had bank transactions in both of the two months before and has none in this one.
- `#against-usual-heading` Against your usual: a row per category that spent something (a category with more refunds than spending has none but still lowers the total), largest first and Uncategorized last, each with a bar, a mark at its usual (`[data-field=usual-mark]`), the amount, and `$125 less` (green), `$424 more`, `About usual` (within $25), or `No usual yet`. Those words are absent when the month has no usual at all. A bar more than three times the next is drawn on its own scale, with `The Bills bar is cut short so the rest are readable.` under the list.
- `#coming-up-heading` `Coming up in January`, or `Expected in November` for an older month, with the total (`[data-field=coming-up-total]`) and every recurring charge by its date after the month, not only the first three. The section is absent with no recurring charge.
- The page streams from `[user, :transactions]`, so it refreshes when a transaction changes. From `@4xl` of `main`'s width the two sections sit side by side.

## How to get to it (user POV)

Sidebar, Transactions, step back to a finished month, then `December check-in` beside the month switcher.

## Driving it with mp.mjs

- `mp.mjs goto /check-in/2026-09 --port N`, then `mp.mjs wait 'main h1' --text 'check-in' --port N` and `mp.mjs text main --port N`.
- The month has to be over in the browser's time zone. To look back on this month before it ends, `mp.mjs zone Pacific/Kiritimati --port N` can move the date forward a day.
- The demo rows from `bin/rails "dev:transactions[100]"` cover a year, so any month in it has categories, a usual, and Coming up.
- A named account needs a synced `BankAccount` that has not reported since the month ended. Read what the page will name with `mp.mjs query 'User.find_by(username: "demo").bank_accounts.behind(Period.month("2026-09", today: Date.current)).map(&:full_name)'`.
- `mp.mjs js '[...document.querySelectorAll("[data-field=bar]")].map(b => b.style.width)' --port N` reads the bar widths.
