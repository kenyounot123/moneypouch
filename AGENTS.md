# Agent rules

Run `bin/ci` and fix what fails. Its checks cover every other rule; these need judgment, so read them before writing code.

- Tell, don't ask: never write another class's columns, chain through its associations, or reach into its state. Add an intention-revealing method on the owner.
- No service objects (`Categorizer#categorize`). Behavior lives on the model that owns the data; check basecamp/fizzy for precedent.
- Name things with the words the UI and the user say (`BankTransaction`, not `Line` or `Entry`). No accounting jargon.
- A change to a feature's copy, selectors, or behavior updates `.claude/skills/verify-moneypouch/features/` in the same commit. Drive the feature with the skill.

When the operator corrects you, fix the mistake and add a check for it in the same change. Add a rule here only when no check can catch it.
