# Changelog

## [0.30.0](https://github.com/kenyounot123/moneypouch/compare/v0.29.1...v0.30.0) (2027-01-01)


### Features

* **check-in:** bring up last month and finish it with Done ([#315](https://github.com/kenyounot123/moneypouch/issues/315)) ([d48807c](https://github.com/kenyounot123/moneypouch/commit/d48807c9fe339de5467675ce1eb82f07b7d17694))
* **check-in:** look back on any finished month on one page ([#313](https://github.com/kenyounot123/moneypouch/issues/313)) ([aabead2](https://github.com/kenyounot123/moneypouch/commit/aabead2c28fe18540c3e821fcf1970c22f2ff655))
* **check-in:** point out what is worth a look and keep the answers ([#314](https://github.com/kenyounot123/moneypouch/issues/314)) ([6cb60a4](https://github.com/kenyounot123/moneypouch/commit/6cb60a433688d177ef8916a73d238978af79b205))
* **composer:** type a tax label as !word when adding ([#318](https://github.com/kenyounot123/moneypouch/issues/318)) ([61b552a](https://github.com/kenyounot123/moneypouch/commit/61b552a0f93d008586847adb8aa6cc31f2fd08ad))
* **receipts:** keep a receipt with a transaction ([#319](https://github.com/kenyounot123/moneypouch/issues/319)) ([f70e659](https://github.com/kenyounot123/moneypouch/commit/f70e6590e46e110d85cb95e3d11f6c97271b7a69))
* **taxes:** download a year's tax folder as one zip ([#320](https://github.com/kenyounot123/moneypouch/issues/320)) ([93a0d2c](https://github.com/kenyounot123/moneypouch/commit/93a0d2cc3046cb9ac46e227bf784c5c5b12e05b8))
* **taxes:** label transactions for taxes ([#316](https://github.com/kenyounot123/moneypouch/issues/316)) ([f0ccacd](https://github.com/kenyounot123/moneypouch/commit/f0ccacd984eee2e3cf1f990bc49b3515302ac6b8))
* **taxes:** see a year of taxes with suggestions from past labels ([#317](https://github.com/kenyounot123/moneypouch/issues/317)) ([e67928f](https://github.com/kenyounot123/moneypouch/commit/e67928fabda450a6ed369f9139108508dec7f9b2))

## [0.29.1](https://github.com/kenyounot123/moneypouch/compare/v0.29.0...v0.29.1) (2026-12-31)


### Bug Fixes

* **bank-sync:** retry when SimpleFIN is still preparing the data ([#303](https://github.com/kenyounot123/moneypouch/issues/303)) ([f90311f](https://github.com/kenyounot123/moneypouch/commit/f90311f876265b9859f92b964687c4d79293ca82))

## [0.29.0](https://github.com/kenyounot123/moneypouch/compare/v0.28.1...v0.29.0) (2026-12-28)


### Features

* **bank-sync:** sync from Overview and Transactions ([#296](https://github.com/kenyounot123/moneypouch/issues/296)) ([0e39f3d](https://github.com/kenyounot123/moneypouch/commit/0e39f3d4667250f4dcc3b93da224f27d2a7f87c9))
* **rules:** add a Rules page to see, understand and change rules ([#300](https://github.com/kenyounot123/moneypouch/issues/300)) ([9c710e9](https://github.com/kenyounot123/moneypouch/commit/9c710e9425d5772de03dc4dd57865ef260e07e93))


### Bug Fixes

* clean release note links, explain the sync limit in Settings, and correct two lines of copy ([#299](https://github.com/kenyounot123/moneypouch/issues/299)) ([66faaac](https://github.com/kenyounot123/moneypouch/commit/66faaacdd2724127d344824f7e1d6ee2ae0dc52c))
* **composer:** return focus to the field after a mouse Undo ([#301](https://github.com/kenyounot123/moneypouch/issues/301)) ([5924653](https://github.com/kenyounot123/moneypouch/commit/59246538168a80d79c6f7808b4e8eecdb7e611e8))

## [0.28.1](https://github.com/kenyounot123/moneypouch/compare/v0.28.0...v0.28.1) (2026-12-27)


### Bug Fixes

* **bank-sync:** hold a renamed account for Same account instead of syncing it twice ([#292](https://github.com/kenyounot123/moneypouch/issues/292)) ([aac7b96](https://github.com/kenyounot123/moneypouch/commit/aac7b969e1658a782ffa82bbe5364c0a42d3ed2a))
* **bank-sync:** keep a daily purchase when the relink moves its day ([#295](https://github.com/kenyounot123/moneypouch/issues/295)) ([9abf114](https://github.com/kenyounot123/moneypouch/commit/9abf11466ff36ba4d2e4fda6232fe9062071061d))
* **deps:** patch websocket, rack and spreadsheet security advisories ([#291](https://github.com/kenyounot123/moneypouch/issues/291)) ([05488b3](https://github.com/kenyounot123/moneypouch/commit/05488b37cd6731dc00d4f74761fd261958efb52a))

## [0.28.0](https://github.com/kenyounot123/moneypouch/compare/v0.27.0...v0.28.0) (2026-11-26)


### Features

* **bank-sync:** tell the Overview when an account stops syncing and let a stopped one start again ([#268](https://github.com/kenyounot123/moneypouch/issues/268)) ([e3f5d11](https://github.com/kenyounot123/moneypouch/commit/e3f5d113c0ddd4c8dc22778fcac60054bdafd3b8))
* **categories:** exclude a whole category from totals ([#259](https://github.com/kenyounot123/moneypouch/issues/259)) ([87b5f5b](https://github.com/kenyounot123/moneypouch/commit/87b5f5bc4752b73e876445b396ec134bbde9e223)), closes [#250](https://github.com/kenyounot123/moneypouch/issues/250)


### Bug Fixes

* **bank-sync:** keep one bank row per transaction across a relink ([#263](https://github.com/kenyounot123/moneypouch/issues/263)) ([00beab2](https://github.com/kenyounot123/moneypouch/commit/00beab2c6573fb3f9eb3c24bf94eac6ec9d0e6fe))
* **bank-sync:** stop wrong missing notices and let Same account take a chosen replacement ([#257](https://github.com/kenyounot123/moneypouch/issues/257)) ([1b6f326](https://github.com/kenyounot123/moneypouch/commit/1b6f326092b9cbf7b5b77921dfd43f7beb9e2467))
* **security:** drop unsafe-inline from style-src ([#265](https://github.com/kenyounot123/moneypouch/issues/265)) ([24fa9f3](https://github.com/kenyounot123/moneypouch/commit/24fa9f30e919eccb39f98577053ef9aec5477354))
* **transactions:** show the Needs a category dot on every row without a category ([#256](https://github.com/kenyounot123/moneypouch/issues/256)) ([02a076d](https://github.com/kenyounot123/moneypouch/commit/02a076dc458b28a4d68c2d67031edd8c666b934b)), closes [#245](https://github.com/kenyounot123/moneypouch/issues/245)

## [0.27.0](https://github.com/kenyounot123/moneypouch/compare/v0.26.0...v0.27.0) (2026-11-25)


### Features

* **onboarding:** teach the first transaction, add Get started and Help ([#251](https://github.com/kenyounot123/moneypouch/issues/251)) ([6fd6440](https://github.com/kenyounot123/moneypouch/commit/6fd6440010e4853fccb8d4fb46ad1996503c0b63))


### Bug Fixes

* **composer:** add on Enter when the word in the open list is complete ([#252](https://github.com/kenyounot123/moneypouch/issues/252)) ([8b37fe4](https://github.com/kenyounot123/moneypouch/commit/8b37fe4b1e5710233886c228960c148d6fbdb3fa))
* **help:** keep Help as the user left it when the page refreshes ([#254](https://github.com/kenyounot123/moneypouch/issues/254)) ([425e9ce](https://github.com/kenyounot123/moneypouch/commit/425e9ce45984309327aa6f0320e7d1cd9beff846))

## [0.26.0](https://github.com/kenyounot123/moneypouch/compare/v0.25.3...v0.26.0) (2026-11-24)


### Features

* **bank-sync:** review possible duplicates of bank rows ([#248](https://github.com/kenyounot123/moneypouch/issues/248)) ([c752336](https://github.com/kenyounot123/moneypouch/commit/c752336a97304833e20441d4b655436fe747c796))

## [0.25.3](https://github.com/kenyounot123/moneypouch/compare/v0.25.2...v0.25.3) (2026-11-24)


### Bug Fixes

* **bank-sync:** carry an account on when its SimpleFIN id changes ([#243](https://github.com/kenyounot123/moneypouch/issues/243)) ([7112637](https://github.com/kenyounot123/moneypouch/commit/7112637ebab87efa7e7fdde7bf575bc42cfccd84))

## [0.25.2](https://github.com/kenyounot123/moneypouch/compare/v0.25.1...v0.25.2) (2026-11-22)


### Bug Fixes

* **deps:** patch Ruby 3.4 and Puma security advisories ([#242](https://github.com/kenyounot123/moneypouch/issues/242)) ([2bb04a7](https://github.com/kenyounot123/moneypouch/commit/2bb04a7297bec4aa0984b8a91675ee13ac6a1cd2))
* focus Got it when the release notes open ([#237](https://github.com/kenyounot123/moneypouch/issues/237)) ([8ea868e](https://github.com/kenyounot123/moneypouch/commit/8ea868e889d1f383637c9576e1b26a4b69dae86f)), closes [#233](https://github.com/kenyounot123/moneypouch/issues/233)

## [0.25.1](https://github.com/kenyounot123/moneypouch/compare/v0.25.0...v0.25.1) (2026-11-12)


### Bug Fixes

* **bank-sync:** let a synced account bring in 90 days later ([#221](https://github.com/kenyounot123/moneypouch/issues/221)) ([ed8eb64](https://github.com/kenyounot123/moneypouch/commit/ed8eb642890bed2ba59336e832ce1fbe3818e9d2))
* **overview:** show the sync spinner next to From your bank ([#219](https://github.com/kenyounot123/moneypouch/issues/219)) ([a379ee0](https://github.com/kenyounot123/moneypouch/commit/a379ee018b95115bc1996ed0a07c1aaa9eb1fa63))

## [0.25.0](https://github.com/kenyounot123/moneypouch/compare/v0.24.0...v0.25.0) (2026-11-08)


### Features

* **import:** show a money breakdown that adds up to the file ([#218](https://github.com/kenyounot123/moneypouch/issues/218)) ([e048bfb](https://github.com/kenyounot123/moneypouch/commit/e048bfb745da76aa73c1ebb6f9f853e16cbea0ff))


### Bug Fixes

* **import:** remove Cancel from the Columns and Categories steps ([#216](https://github.com/kenyounot123/moneypouch/issues/216)) ([bb87bee](https://github.com/kenyounot123/moneypouch/commit/bb87beeb3a925ec42fb04f14226d425275635440))

## [0.24.0](https://github.com/kenyounot123/moneypouch/compare/v0.23.1...v0.24.0) (2026-11-05)


### Features

* **overview:** show Income and Spent side by side instead of Overspent ([#211](https://github.com/kenyounot123/moneypouch/issues/211)) ([dcd98a5](https://github.com/kenyounot123/moneypouch/commit/dcd98a5ac68ec22431c6cdccd55fcbd418e693a2))


### Bug Fixes

* **bank-sync:** start Sync it 90 days back and sync at once ([#213](https://github.com/kenyounot123/moneypouch/issues/213)) ([b7c3e34](https://github.com/kenyounot123/moneypouch/commit/b7c3e34fa6b585152efa5f64aa9f66947b893277))

## [0.23.1](https://github.com/kenyounot123/moneypouch/compare/v0.23.0...v0.23.1) (2026-11-03)


### Bug Fixes

* **transactions:** truncate a long transfer label on rows ([#209](https://github.com/kenyounot123/moneypouch/issues/209)) ([b5aae06](https://github.com/kenyounot123/moneypouch/commit/b5aae060533893c03f62da29b3119db4c0bc06e5))

## [0.23.0](https://github.com/kenyounot123/moneypouch/compare/v0.22.0...v0.23.0) (2026-11-02)


### Features

* **overview:** name the amount on every chart, with a dollar axis ([#208](https://github.com/kenyounot123/moneypouch/issues/208)) ([0f66b1e](https://github.com/kenyounot123/moneypouch/commit/0f66b1ef4b724c9dc12532786e6491c50b214d12))


### Bug Fixes

* **settings:** flip the shortcuts toggle on click ([#201](https://github.com/kenyounot123/moneypouch/issues/201)) ([72c1464](https://github.com/kenyounot123/moneypouch/commit/72c1464287d9b4b890ed9577c22cc1dbf6949dbe))

## [0.22.0](https://github.com/kenyounot123/moneypouch/compare/v0.21.0...v0.22.0) (2026-10-30)


### Features

* **shortcuts:** a cheat sheet of every keyboard shortcut, from Settings or ? ([#199](https://github.com/kenyounot123/moneypouch/issues/199)) ([cc25d1b](https://github.com/kenyounot123/moneypouch/commit/cc25d1b6642ae9077ccae7bd75d07bd50a2b7c07))


### Bug Fixes

* **settings:** line up the version and Sign out with the right column ([#198](https://github.com/kenyounot123/moneypouch/issues/198)) ([ed2b6db](https://github.com/kenyounot123/moneypouch/commit/ed2b6db5f5968198a800935f5acb5ce2cbeda38b))

## [0.21.0](https://github.com/kenyounot123/moneypouch/compare/v0.20.1...v0.21.0) (2026-10-30)


### Features

* **demo:** a public demo where each visitor tries MoneyPouch in a private sandbox ([#194](https://github.com/kenyounot123/moneypouch/issues/194)) ([23cf42b](https://github.com/kenyounot123/moneypouch/commit/23cf42b8bb347cea10af6396ee0b20957f7a4136))

## [0.20.1](https://github.com/kenyounot123/moneypouch/compare/v0.20.0...v0.20.1) (2026-10-30)


### Bug Fixes

* **palette:** center the composer on the content column, like the toast ([#192](https://github.com/kenyounot123/moneypouch/issues/192)) ([3f673c5](https://github.com/kenyounot123/moneypouch/commit/3f673c563ecd09877a2bb705e6f4ed3db7bf506f))
* **palette:** let a click on the toast's Undo land while the palette is open ([#189](https://github.com/kenyounot123/moneypouch/issues/189)) ([c217a62](https://github.com/kenyounot123/moneypouch/commit/c217a62300491a3aef74bdcba2f67551507a137b))
* **transactions:** tell the note icon from the edit icon at a glance ([#191](https://github.com/kenyounot123/moneypouch/issues/191)) ([09c4a10](https://github.com/kenyounot123/moneypouch/commit/09c4a107b336969f2f2ab00c8f0917f57ff19126))

## [0.20.0](https://github.com/kenyounot123/moneypouch/compare/v0.19.0...v0.20.0) (2026-10-29)


### Features

* keyboard shortcuts for categorizing, search, and months ([#187](https://github.com/kenyounot123/moneypouch/issues/187)) ([dd7669a](https://github.com/kenyounot123/moneypouch/commit/dd7669a78f22eccd6b47ad422e60e608a74d5411))


### Bug Fixes

* **sidebar:** keep the Ctrl K chip inside the Add button ([#186](https://github.com/kenyounot123/moneypouch/issues/186)) ([74daf3e](https://github.com/kenyounot123/moneypouch/commit/74daf3ef6bbc7f092473908104c8eaab87f6daa7))
* **simplefin:** say the overview's bank block is sorted when it has no rows ([#183](https://github.com/kenyounot123/moneypouch/issues/183)) ([2427c45](https://github.com/kenyounot123/moneypouch/commit/2427c4580e7f2085ebbca4143470bfd3a45a81c4))

## [0.19.0](https://github.com/kenyounot123/moneypouch/compare/v0.18.0...v0.19.0) (2026-10-28)


### Features

* **transactions:** add to an income category as money in ([#180](https://github.com/kenyounot123/moneypouch/issues/180)) ([c9e1b6a](https://github.com/kenyounot123/moneypouch/commit/c9e1b6ac28f6bd531d123db0b5bb5634f03e3760))

## [0.18.0](https://github.com/kenyounot123/moneypouch/compare/v0.17.0...v0.18.0) (2026-10-28)


### Features

* **brand:** replace the EXP pouch with Pip ([#178](https://github.com/kenyounot123/moneypouch/issues/178)) ([27bad81](https://github.com/kenyounot123/moneypouch/commit/27bad81f8738c87ebc8b1c3b1cd6cb89f9c24e98))
* **transactions:** edit a transaction's name, amount, and date ([#176](https://github.com/kenyounot123/moneypouch/issues/176)) ([1214734](https://github.com/kenyounot123/moneypouch/commit/12147349f4f7bac71444b18e308f2db59c5afff4))

## [0.17.0](https://github.com/kenyounot123/moneypouch/compare/v0.16.0...v0.17.0) (2026-10-28)


### Features

* **layout:** fill the page width on Settings, Categories and Trends ([#174](https://github.com/kenyounot123/moneypouch/issues/174)) ([aeca4dd](https://github.com/kenyounot123/moneypouch/commit/aeca4ddcf30bb97c0a8604078c765d8f761b3e13))
* **transactions:** show that columns sort and teach the search syntax ([#173](https://github.com/kenyounot123/moneypouch/issues/173)) ([42fea0f](https://github.com/kenyounot123/moneypouch/commit/42fea0f0ec6cf900c2ad53fe8711d6f4e49f48d3))

## [0.16.0](https://github.com/kenyounot123/moneypouch/compare/v0.15.0...v0.16.0) (2026-10-27)


### Features

* **composer:** keep the calendar open while a date is typed ([#171](https://github.com/kenyounot123/moneypouch/issues/171)) ([89c88ce](https://github.com/kenyounot123/moneypouch/commit/89c88ce09f1fb69480e39ee33b3a696de9db557e))

## [0.15.0](https://github.com/kenyounot123/moneypouch/compare/v0.14.0...v0.15.0) (2026-10-27)


### Features

* **accounts:** close registration after the first account ([#165](https://github.com/kenyounot123/moneypouch/issues/165)) ([e963a48](https://github.com/kenyounot123/moneypouch/commit/e963a483de4215eaab0043b76e9c20ba0a6cdf95))
* **passwords:** reset a password without email ([#166](https://github.com/kenyounot123/moneypouch/issues/166)) ([cb30465](https://github.com/kenyounot123/moneypouch/commit/cb304652022e86409d81f16dae18efd403267455))
* **transactions:** search with suggested tokens ([#162](https://github.com/kenyounot123/moneypouch/issues/162)) ([7b17bb1](https://github.com/kenyounot123/moneypouch/commit/7b17bb1bf630c0fd4da396f10c6deb6079fe9a4b))
* **transactions:** sort the list by column ([#164](https://github.com/kenyounot123/moneypouch/issues/164)) ([0f2fa84](https://github.com/kenyounot123/moneypouch/commit/0f2fa84adb787236fe8d7ceb2f53540bcc922094))


### Bug Fixes

* **passwords:** make a reset link with the address its account uses ([#168](https://github.com/kenyounot123/moneypouch/issues/168)) ([62c38f0](https://github.com/kenyounot123/moneypouch/commit/62c38f0f16053fc7df2127d44ad45fe8e9f65b3c))

## [0.14.0](https://github.com/kenyounot123/moneypouch/compare/v0.13.1...v0.14.0) (2026-10-25)


### Features

* **sidebar:** open the add palette from a sidebar button on every page ([#157](https://github.com/kenyounot123/moneypouch/issues/157)) ([29b275b](https://github.com/kenyounot123/moneypouch/commit/29b275bc38eb1872784fc63247cdcc3885bcaa1f))


### Bug Fixes

* **composer:** fit eight categories in the # list again ([#160](https://github.com/kenyounot123/moneypouch/issues/160)) ([15e9311](https://github.com/kenyounot123/moneypouch/commit/15e93111280f055c2eee811db265b27284cfc2ac))
* **overview:** color the Uncategorized bar like any other category ([#159](https://github.com/kenyounot123/moneypouch/issues/159)) ([7b65807](https://github.com/kenyounot123/moneypouch/commit/7b6580768a7b4fc530f47632a85e35b1d6782f8e))

## [0.13.1](https://github.com/kenyounot123/moneypouch/compare/v0.13.0...v0.13.1) (2026-10-25)


### Bug Fixes

* **bank-sync:** pair a card payment that a rule marked as a transfer ([#151](https://github.com/kenyounot123/moneypouch/issues/151)) ([c916fb6](https://github.com/kenyounot123/moneypouch/commit/c916fb676a1d8b14e131568c3a45439e6dd442cf))
* **ui:** keep selected labels at one weight so they stop growing ([#155](https://github.com/kenyounot123/moneypouch/issues/155)) ([84d1a2f](https://github.com/kenyounot123/moneypouch/commit/84d1a2f9cf9c01057b121a2743377157fcae964e))

## [0.13.0](https://github.com/kenyounot123/moneypouch/compare/v0.12.0...v0.13.0) (2026-10-24)


### Features

* **bank-sync:** list the SimpleFIN token steps and connect with a button ([#145](https://github.com/kenyounot123/moneypouch/issues/145)) ([837db4f](https://github.com/kenyounot123/moneypouch/commit/837db4f4830fc8a336d81ec9290399751eaf2d23))
* **bank-sync:** name the bank on each row in the overview's From your bank block ([#147](https://github.com/kenyounot123/moneypouch/issues/147)) ([4eabf6b](https://github.com/kenyounot123/moneypouch/commit/4eabf6be6b4fdfed00b416824b71530c79135ff5))
* **bank-sync:** pair a card payment with its other half as a transfer ([#148](https://github.com/kenyounot123/moneypouch/issues/148)) ([1332910](https://github.com/kenyounot123/moneypouch/commit/133291065dca4cf0eb2eb32bffedf432d6f3d3fd))
* **categories:** add up one span of months on both category pages ([#150](https://github.com/kenyounot123/moneypouch/issues/150)) ([c29026d](https://github.com/kenyounot123/moneypouch/commit/c29026d2597b44513b10c68f82eab77d227c773d))


### Bug Fixes

* **bank-sync:** keep rows that need a category on From your bank after Done ([#149](https://github.com/kenyounot123/moneypouch/issues/149)) ([9991052](https://github.com/kenyounot123/moneypouch/commit/9991052762d17be8fcf8730f668c6c52fc9433a8))

## [0.12.0](https://github.com/kenyounot123/moneypouch/compare/v0.11.0...v0.12.0) (2026-10-24)


### Features

* **categories:** open a category's transactions on its own page and lock Income ([#141](https://github.com/kenyounot123/moneypouch/issues/141)) ([34ce6b4](https://github.com/kenyounot123/moneypouch/commit/34ce6b4d80ca7f56cc62bca9510b99859b91a39d))
* **categories:** rename, merge, delete and move categories on a Categories page ([#139](https://github.com/kenyounot123/moneypouch/issues/139)) ([8ddd72c](https://github.com/kenyounot123/moneypouch/commit/8ddd72c8de062dde567cdd50b07341ffa8e47555))
* **trends:** shade each category's months in a heatmap and say net like the rest of the app ([#143](https://github.com/kenyounot123/moneypouch/issues/143)) ([9f7994c](https://github.com/kenyounot123/moneypouch/commit/9f7994c1516d667e215d97ede049335f592540e8))
* **trends:** show how spending and income change over 12 months on a Trends page ([#142](https://github.com/kenyounot123/moneypouch/issues/142)) ([4dacb59](https://github.com/kenyounot123/moneypouch/commit/4dacb5970e10acbd55266007e7c29d64ac49fc09))

## [0.11.0](https://github.com/kenyounot123/moneypouch/compare/v0.10.0...v0.11.0) (2026-10-23)


### Features

* **security:** turn on a content security policy and replace the inline handlers ([79de26b](https://github.com/kenyounot123/moneypouch/commit/79de26be647a3e13ebd78733661c975aa37c3afa))
* **theme:** pick a color theme that works in light and dark mode ([#136](https://github.com/kenyounot123/moneypouch/issues/136)) ([36fe08e](https://github.com/kenyounot123/moneypouch/commit/36fe08eee11dacd8462154c673019ade79889efa))


### Bug Fixes

* **simplefin:** start the 90-day history on the first day a sync fetches ([86e09d1](https://github.com/kenyounot123/moneypouch/commit/86e09d179f5f77718695714e4dc77078a46735f1))

## [0.10.0](https://github.com/kenyounot123/moneypouch/compare/v0.9.0...v0.10.0) (2026-10-22)


### Features

* **import:** ask where each category's money in goes ([#129](https://github.com/kenyounot123/moneypouch/issues/129)) ([27372fe](https://github.com/kenyounot123/moneypouch/commit/27372fe90a50cb8e8d525f1202fbe482799a9208))
* **import:** replace the step row and header buttons with a breadcrumb trail ([#131](https://github.com/kenyounot123/moneypouch/issues/131)) ([2713795](https://github.com/kenyounot123/moneypouch/commit/27137956e4bfc6488e3dae9cf8bdb99805cf9763))
* **transactions:** put Add a note first in the row actions and keep the Excluded tag visible on hover ([#133](https://github.com/kenyounot123/moneypouch/issues/133)) ([63463c6](https://github.com/kenyounot123/moneypouch/commit/63463c69fffdaf3e26bef436685ef5adfaaa109f))


### Bug Fixes

* **import:** clearer column field list and import steps ([#125](https://github.com/kenyounot123/moneypouch/issues/125)) ([c957e49](https://github.com/kenyounot123/moneypouch/commit/c957e497b8a209712640028d64b4b3266e37f6dd))
* **sidebar:** open the sidebar as a sheet on phones ([#127](https://github.com/kenyounot123/moneypouch/issues/127)) ([82eaba6](https://github.com/kenyounot123/moneypouch/commit/82eaba62d36644123b6fe7998c7c0ba868d35158))
* **transactions:** always show the day total ([#130](https://github.com/kenyounot123/moneypouch/issues/130)) ([fb4d567](https://github.com/kenyounot123/moneypouch/commit/fb4d567477e9ae369984888cb02f3cc6f59477cd))

## [0.9.0](https://github.com/kenyounot123/moneypouch/compare/v0.8.0...v0.9.0) (2026-10-19)


### Features

* **import:** explain each column choice on the Columns step ([#121](https://github.com/kenyounot123/moneypouch/issues/121)) ([1a84c6e](https://github.com/kenyounot123/moneypouch/commit/1a84c6e1d122c1c7b35149bbc66ebd572f7f0ae5))
* **settings:** show the running version under About ([#123](https://github.com/kenyounot123/moneypouch/issues/123)) ([6a45473](https://github.com/kenyounot123/moneypouch/commit/6a4547329bbab1f0c8b27ca9233221a757c24b23))

## [0.8.0](https://github.com/kenyounot123/moneypouch/compare/v0.7.0...v0.8.0) (2026-10-18)


### Features

* **docker:** install MoneyPouch with one command on any OS ([#117](https://github.com/kenyounot123/moneypouch/issues/117)) ([10c8436](https://github.com/kenyounot123/moneypouch/commit/10c8436b5e9e2fdc0a2b4138c8fb96781bab0481))
* **releases:** show what changed after an update ([#118](https://github.com/kenyounot123/moneypouch/issues/118)) ([e13ec8b](https://github.com/kenyounot123/moneypouch/commit/e13ec8b7977292ed2b1caa5ce58eb7ad96c10b68))

## [0.7.0](https://github.com/kenyounot123/moneypouch/compare/v0.6.0...v0.7.0) (2026-10-18)


### Features

* **categories:** every category is spending or income, and money in offsets its own category ([#109](https://github.com/kenyounot123/moneypouch/issues/109)) ([314cc1a](https://github.com/kenyounot123/moneypouch/commit/314cc1ab640f5ba40d6b53f1f71b39fa41c7345c))
* **composer:** color the shorthand in the field and sum it up in one line ([#110](https://github.com/kenyounot123/moneypouch/issues/110)) ([2f1fa2a](https://github.com/kenyounot123/moneypouch/commit/2f1fa2a38f71de2c84520802b0c4d450557db0d1))
* **overview:** show money in green and add sample paychecks as income ([#106](https://github.com/kenyounot123/moneypouch/issues/106)) ([391f0bb](https://github.com/kenyounot123/moneypouch/commit/391f0bb3b8c25032e7d1f886ba3d7ec9027f69a3))
* **overview:** summary chart follows the period and keeps bars on screen while one is in focus ([#104](https://github.com/kenyounot123/moneypouch/issues/104)) ([deda440](https://github.com/kenyounot123/moneypouch/commit/deda44063d594b4af2a5498fe4480934926b5b5b))
* **transactions:** replace the month footer with a back-to-top button ([#103](https://github.com/kenyounot123/moneypouch/issues/103)) ([fbc6581](https://github.com/kenyounot123/moneypouch/commit/fbc658115e302bf2bdd920e97d922084f6c4c669))


### Bug Fixes

* explain SimpleFIN in Settings and drop "so far" from the summary readout ([#108](https://github.com/kenyounot123/moneypouch/issues/108)) ([33f0fd7](https://github.com/kenyounot123/moneypouch/commit/33f0fd7cb790dc84d19f794841a37ecdcfe37ed4))
* **simplefin:** keep a cancelled sync from saving the bank's late answer ([#115](https://github.com/kenyounot123/moneypouch/issues/115)) ([1a7042d](https://github.com/kenyounot123/moneypouch/commit/1a7042daf0699fa91a33579ef25e131039baac39))
* **transactions:** clear a category by saving an empty picker ([#107](https://github.com/kenyounot123/moneypouch/issues/107)) ([be84a00](https://github.com/kenyounot123/moneypouch/commit/be84a00da54b06a05d262866c98e6b4cdcdde818))

## [0.6.0](https://github.com/kenyounot123/moneypouch/compare/v0.5.0...v0.6.0) (2026-10-16)


### Features

* **settings:** download every transaction as a CSV file ([#95](https://github.com/kenyounot123/moneypouch/issues/95)) ([d63baf7](https://github.com/kenyounot123/moneypouch/commit/d63baf73fb6579c02c6e2efdc58f46dc011c50ff))
* **transactions:** hand-drawn row action icons and a clearer filter bar ([#100](https://github.com/kenyounot123/moneypouch/issues/100)) ([b4eeeb8](https://github.com/kenyounot123/moneypouch/commit/b4eeeb8e41e9d7f3dc9bb7a52c071c2fa45a8e41))


### Bug Fixes

* **import:** bring in transfers and multi-line notes, and skip rows already in the account ([#96](https://github.com/kenyounot123/moneypouch/issues/96)) ([8fc9de0](https://github.com/kenyounot123/moneypouch/commit/8fc9de0592cfb7ed33a028a24a7d5b517db6577d))
* **palette:** cover the scrollbar gutter with the scrim while a dialog is open ([#99](https://github.com/kenyounot123/moneypouch/issues/99)) ([39b5ff3](https://github.com/kenyounot123/moneypouch/commit/39b5ff307e87ddcad713ed38cf1e6544fc27af44))


### Performance Improvements

* **transactions:** refresh other screens when a change commits ([#102](https://github.com/kenyounot123/moneypouch/issues/102)) ([aa076e9](https://github.com/kenyounot123/moneypouch/commit/aa076e9f66418ed1364bbe9d31413df4bde4aeaf))
* **transactions:** render a busy month in pages of whole days ([#101](https://github.com/kenyounot123/moneypouch/issues/101)) ([113e30b](https://github.com/kenyounot123/moneypouch/commit/113e30b3afb711118712aef87ba055619cf31f17))

## [0.5.0](https://github.com/kenyounot123/moneypouch/compare/v0.4.0...v0.5.0) (2026-10-16)


### Features

* **import:** import expense history from an Excel or CSV file ([#92](https://github.com/kenyounot123/moneypouch/issues/92)) ([04c099c](https://github.com/kenyounot123/moneypouch/commit/04c099cf3ecbc44f895ca0804702dd9699801010))
* **import:** read a CSV or xlsx file and turn its rows into transactions ([#91](https://github.com/kenyounot123/moneypouch/issues/91)) ([effcaad](https://github.com/kenyounot123/moneypouch/commit/effcaad4b4f07066478f2beb0a9c15459cf7e9dc))
* **overview:** chart slot with a spending and summary toggle, bank count badge, and Show all headers ([#86](https://github.com/kenyounot123/moneypouch/issues/86)) ([cbb9297](https://github.com/kenyounot123/moneypouch/commit/cbb929775042050ae2c9518e515c3a5d296a2d43))
* **transactions:** add an Excluded flag that keeps a row listed but out of every total ([#89](https://github.com/kenyounot123/moneypouch/issues/89)) ([4e15d4f](https://github.com/kenyounot123/moneypouch/commit/4e15d4f134a5227f94b7e940669d78ede8fb1805))


### Bug Fixes

* **import:** one layout for both steps, right-aligned amounts, toast above the composer ([#93](https://github.com/kenyounot123/moneypouch/issues/93)) ([cc57b43](https://github.com/kenyounot123/moneypouch/commit/cc57b43f60eab0dff2c592ce24a075460eaee36f))

## [0.4.0](https://github.com/kenyounot123/moneypouch/compare/v0.3.0...v0.4.0) (2026-10-13)


### Features

* **transactions:** turn /transactions into a month ledger ([#78](https://github.com/kenyounot123/moneypouch/issues/78)) ([131a5d8](https://github.com/kenyounot123/moneypouch/commit/131a5d874e70ab9024305bc04c4e72f85d47014c))

## [0.3.0](https://github.com/kenyounot123/moneypouch/compare/v0.2.0...v0.3.0) (2026-10-13)


### Features

* **palette:** dim the page behind the palette to 40% in light mode ([#74](https://github.com/kenyounot123/moneypouch/issues/74)) ([c12c8ff](https://github.com/kenyounot123/moneypouch/commit/c12c8ff4d9bb824a5328333db0f39cc2aaa002ca))


### Bug Fixes

* **transactions:** keep the row height when the category picker opens ([#76](https://github.com/kenyounot123/moneypouch/issues/76)) ([ef5e194](https://github.com/kenyounot123/moneypouch/commit/ef5e1941e44ed6d5ce6381880fbc3f35c129d39b))

## [0.2.0](https://github.com/kenyounot123/moneypouch/compare/v0.1.0...v0.2.0) (2026-10-12)


### Features

* **docker:** support installing with ONCE ([#69](https://github.com/kenyounot123/moneypouch/issues/69)) ([a38481a](https://github.com/kenyounot123/moneypouch/commit/a38481a3e79838003b24514f9d7f22404cd662c1))

## 0.1.0 (2026-10-12)


### Features

* **brand:** use the app's pouch for the favicon and app icon ([#66](https://github.com/kenyounot123/moneypouch/issues/66)) ([0fe2fcf](https://github.com/kenyounot123/moneypouch/commit/0fe2fcf95e25be7215d5e4f14fad0474c161caa2))
* **release:** publish a Docker image to GHCR on each release ([#64](https://github.com/kenyounot123/moneypouch/issues/64)) ([bdd57ff](https://github.com/kenyounot123/moneypouch/commit/bdd57ff5fdc2ef0e5afa9d2bb34a24a6c55dae01))
