# Trends

## Sub-features

- `/trends` (`TrendsController#show`, `Trends` in `app/models/trends.rb`) reads the signed-in user's kept transactions over the last 12 months, this month included. `<h1>Trends</h1>`, then sections that each have an `h2` with an id and `aria-labelledby`. The page streams from `[user, :transactions]`, so it refreshes when a transaction changes.
- Empty state while fewer than two full past months have data (`Trends::FULL_MONTHS_NEEDED`, this month does not count): `Trends fill in once you have two full months of transactions.` with `[role=meter][aria-label="Full months"]` (`aria-valuemax=2`) and `N of 2 months`.
- `#glance-heading` Year at a glance: the span on the right (`Nov 2025–Oct 2026`), the sentence `You earned $X and spent $Y, for a net of +$Z.` (the net clause only when it is positive), an Income (`bg-income`, green) and Spent (`bg-data`) legend, the Overview's dollar axis (`welcome/_axis`, gridlines with `$10k`-style labels on the right, the strip ending `mr-11` short of them), and `[role=group][aria-label=Months]` with 12 links to `/transactions?month=YYYY-MM`. The strip runs row-reverse, so the first link in the DOM is this month (`aria-label="Oct (present) · income $2,400 · spent $653"`) and the last is the oldest. This month is drawn faded with `present` under its name, and a month with a positive net shows `Net +$N`.
- Under Year at a glance, each section only when it has something: `#recurring-heading` Recurring charges on the left (`$X a month` on the right; a charge needs three months, one row a month, amounts within 20%, and a last charge within 45 days; rows read `Usually on the 8th`), and on the right `#notes-heading` Good news (up to four notes such as `September was your lowest Groceries month in 7 months.` and `Your net was positive in 3 of the last 6 months.`, plus `Your <name> charge stopped.` (neutral tone) and `New income from <name>.` under the same heading; category notes link to the category's page) then `#income-heading` Income (`Last 12 months`; each source's name and total, plus `Usually arrives on the 1st and 15th` when its days repeat, `TrendsHelper`). Side by side from `@4xl` of `main`'s width (896px); either side alone takes the full width. A whole recurring or income row links to `/transactions?q="<name>"` (`Transaction::Query.text_token`), and the name underlines on hover.

## How to get to it (user POV)

Sidebar, Trends. Or `Show all` beside Coming up on the Overview.

## Driving it with mp.mjs

- `mp.mjs goto /trends --port N`, then `mp.mjs js '[...document.querySelectorAll("main section h2")].map(h => h.id + ":" + h.innerText)' --port N` lists the sections present.
- `mp.mjs query 'Trends.new(User.find_by(username: "demo").transactions, today: Date.current).ready?'` says which state to expect.
- Month links: `mp.mjs js '[...document.querySelectorAll("[role=group][aria-label=Months] a")].map(a => a.getAttribute("aria-label"))' --port N`. `mp.mjs click '[role=group][aria-label=Months] a' --port N` opens this month's ledger.
- Empty state: sign in as a new account (see [onboarding.md](onboarding.md)), `goto /trends`, and read `[role=meter][aria-label="Full months"]`'s `aria-valuenow`.
- `mp.mjs resize 375 812 --port N` prints `scrollWidth=375`; the month strip scrolls inside itself on a phone.

## Gotchas

- The demo data from `bin/rails "dev:transactions[N]"` spreads over 365 days, so the page is ready, but which notes show depends on the random rows. The monthly rows are fixed, so after one run Recurring charges lists Rent, Equinox, Comcast, Verizon, Netflix, and Spotify, and Income lists Paycheck. A second run doubles every monthly row, which breaks the one-row-a-month rule, and Recurring charges and the Overview's Coming up disappear.
