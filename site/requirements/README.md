# The seven requirement lists for amate (iPhone and Mac)

This is the data that puts the requirements of amate into seven lists (things × operations × permissions, screens, settings, external systems, external things × operations, data model, and procedures). It was written by reading the code on amate-apple's main (first at 9e44e08, extended at 6081ee0). For now, only the following scope is made into rows.

- What the shell (`Amate/`) and the patches (`patches/qm-ios/`) touch, plus sign-in, sign-out, switching workspaces, and notifications
- The screens opened by the UI test tour (`AmateUITests/AmateScreensUITests.swift`): the conversation list, a conversation, a new conversation, search, the account menu, and More with its 13 tiles. Also the operations from those screens that read or change things on the device (drafts, attachments, temporary files, UserDefaults, OS permissions, and OS calls)
- The menu bar, the reopen window and the one-line request field of the Mac app (`AmateMac/`), and the operations from those screens that read or change things on the device (the session in Keychain, images on the clipboard, images dragged in, selected text, answers copied to the clipboard, a capture of a window or screen the person chose, and UserDefaults)

The screens beyond the tiles (detail, create, edit and so on) are not yet made into rows.

## Files

- `data/rows.json`: Things × operations × permissions (ROWS). Only operations that read or change things on the device are made into rows. Requests sent to the AMATE portal are made into rows of external things × operations
- `data/screens.json`: The list of screens (SCREENS)
- `data/settings.json`: Settings (ST, SCL, GN, GATE). They live in settings files (`Configuration.xcconfig`, `project.yml`) and on the device (UserDefaults, OS settings, OS permissions, and launch arguments)
- `data/external.json`: External systems (XS), exits that are not in any list (XO), and parts that do not talk to the outside (parts)
- `data/xops-manual.json`: The hand-written part of external things × operations: values common to all rows (`common`) and per-path exceptions (`rows`; linked to operations by `a_ops`)
- `data/routes-extra.json`: Paths assembled by adding variables. They cannot be picked up from literals in the code, so the markers for where each path is called are written by hand
- `data/dmodel.json`: The data model (DMR, DMOP). The app has no DB, so the things the device holds (Keychain, files, temporary files) are made into rows. UserDefaults and OS permissions are placed in settings
- `data/steps.json`: Procedures (TJ)
- `data/config.json`: The permission columns (サインイン前の人, サインインした利用者, 仕組み) and the page text
- `data/details.json`: Requirement details (RD). Each one is a statement of behavior that must hold, made by splitting a row of the seven lists into finer parts, held in English (`en`) and Japanese (`ja`). `from` holds ids of rows in the seven lists. Numbers start at RD-62 and are never reused
- `data/nonfunctional.json`: The non-functional requirements list (NF). It holds requirements that do not become rows in the seven lists (language, supported devices, rules kept by CI, and declarations to the OS). `ipa` is the item number in IPA's Non-Functional Requirements Grade 2018, `verify` is how it is verified (a CI job or manual), and `links` are the rows in the seven lists and the requirement details it links to
- `index.html`: The page of the seven lists. Built by "Rebuilding and checking" below (do not edit by hand)
- `lists.ts`: Combines the 6 files into one JSON to pass to the page script. The output is not committed
- `details.ts`, `nonfunctional.ts`: When copying to the site, add the requirement details and non-functional requirements views to the page
- `routes.md`, `data/xops.json`: Built by `routes.ts` (do not edit by hand)
- `data/upstream-routes.json`: The routes of `routes.md` as AMATE's route table holds them (`deploy/layers/amate/six-lists/links/route-promises.json` in son-risa/amate), with the AMATE promises behind each, and the AMATE commit it was copied from. Built by `upstream.ts` (`node site/requirements/upstream.ts <route-promises.json> <amate commit>`; do not edit by hand). req-tools `links.ts` reads it as `upstream`, so a route held by an AMATE promise is counted as AMATE's promise, not as a hole of this app. Copy it again after taking in a newer AMATE

## Locations are built from markers

The location fields (`at`, `file`, `e`, `reader`) in the seven lists' source files are not written by hand. Next to each one, write a marker (`<field>_mark`: `{ "file": path from the root, "find": a string that appears exactly once in that file }`. When `find` spans several lines, `pick` can name which line of `find` becomes the location; without it, all lines of `find` are used), and `places.ts` turns it into `file:line`.

Locations point to lines in the committed upstream copy (`upstream/qm-ios/QM/`), `Amate/`, `patches/` and so on. The patches are applied to the upstream copy at build time, so a location that points to an upstream line the patches change (delete or replace) drifts from the code that is built. `places.ts` stops in these cases:

- `find` does not appear exactly once in the file, or `pick` is outside the lines of `find`
- The location lands on an upstream line that a patch changes. To point to a line that a patch adds, use the line in `patches/qm-ios/*.patch` as the location

The lines that patches change are collected by applying the patches in order to the upstream copy and taking the old-side lines of the difference between before and after (`lib.ts`). Lines around a place where lines are only added do not change, so they do not stop it.

## The route catalog and external things × operations

`routes.ts` picks up, from the Swift in the upstream copy and in `Amate/`, the paths of requests sent to the AMATE portal (strings starting with `api/` or `auth/`, and the first argument of fetch and similar calls). String interpolations become `:id`, and `condition ? "a" : "b"` becomes 2 paths. It adds the paths in `data/routes-extra.json` and drops the literals listed under its `replaced` (a literal whose last segment is a variable, such as `mutate(action)`, when `extra` lists each real path it builds), writes the catalog in `routes.md`, then makes one row of external things × operations for each path in the catalog and writes them to `data/xops.json`. The method cannot be fully decided from the code, so the catalog key is the path alone. Common values are written only once, in `XOR_COMMON`. `OPEXT` (operation → external systems) and `XS_PARENTS` (external system → operations) are derived from `a_ops`.

## Rebuilding and checking

After changing the data, run the following in order from the repo root.

```sh
node site/requirements/places.ts
node site/requirements/routes.ts
node site/requirements/check.ts
node site/requirements/lists.ts /tmp/lists.json
node <req-tools>/build.ts --config site/requirements/data/config.json --lists /tmp/lists.json --steps site/requirements/data/steps.json --out site/requirements
node <req-tools>/qa/generate.ts --data site/requirements/data --ledger .vicara/ledger --lists /tmp/lists.json --out requirements/qa --repo son-risa/amate-apple
node <req-tools>/facts.ts --config <req-tools>/systems/amate-apple/links.json --root . --ledger .vicara/ledger --repo son-risa/amate-apple --out requirements/facts.json
```

The last line rebuilds the question-answering skill (the QA files) in `requirements/qa/` at the repo root. The script is in the public son-risa/req-tools, and `<req-tools>` is where it is checked out. Match the version to the commit that CI (`.github/workflows/requirements.yml`) pins. Put the `--lists` file outside the tree (`source.json` records a file outside the tree by which `--lists` argument it is, so it comes out the same locally and in CI). Run it in any PR that changes the seven lists or the ledger (`.vicara/ledger/`); CI checks it with `--check`. `requirements/qa/manual/` is a place for people to write, and the script does not touch it (nothing is there for now; if you add one, write `manual/rules.md` in English and it goes into SKILL.md as answering rules specific to amate-apple). `page` in `data/config.json` is the URL of the public page, and each ID in the files gets a link to its row on the page.

The facts line rebuilds `requirements/facts.json`: the numbers of promises, tests, mutation targets and rows of each list, and each promise's text. The home page (docs.amate.ai) reads this file instead of the seven lists. It holds no commit or date, so it changes only when the seven lists, the requirement details, the non-functional requirements list or the ledger change; run it in the same PRs as the QA files. CI checks it with `--check`.

The page script `build.ts` (its template is `page.html`) is in the public son-risa/req-tools, and `<req-tools>` is where it is checked out. Build both the page and the QA files from the single req-tools commit that CI pins (currently 2c87e93). If you use different versions, the tool hash written in the QA files' `source.json` differs from CI's, and CI turns red. Before building the page, the script checks the procedures against the six lists, and stops if a step names a setting that the step's actor does not change (the actor of a step and the `who` of a setting row use the same names as the permission columns).

CI (`.github/workflows/requirements.yml`) runs `routes.ts --check`, `places.ts --check` and `check.ts`, then, with the pinned req-tools, `qa/generate.ts --check`, `facts.ts --check` and `pages.ts`, and turns red if any of them exits with 1. `pages.ts` reads `site/doc-sources.json`, the map from each page of `site/en` and `site/ja` to the code paths it describes; CI only checks that the map names every page and only paths that exist, and a daily job in son-risa/req-tools keeps an issue open while any page has commits to its paths after it was last changed or reviewed. After checking a page against the code, set its `reviewed` to that commit's sha. `--check` writes nothing and only checks whether the current files are the same as the rebuilt result.

On a pull request, CI also runs `drift.ts --pr` of req-tools with the settings in `.vicara/follow.json`. It lists the code files whose promises (tied to them by the mutation targets) did not change in the same PR. If there are any, the check turns red. If the behaviour stays the same, say so in a commit message: `No-Change: <file path>: <reason, 10 characters or more>`.

`check.ts` checks the following.

- Each path in `routes.md` appears exactly once in the `routes` of external things × operations
- Each row has as many permission cells as there are columns (3), and each value is one of the defined words
- Every id link in the seven lists exists (screen → operations and screens, menu destinations, setting names, `GATE`, `GN`, `SCL`, external thing × operation → external system and operations, `OPEXT`, and `DMOP` of tables)
- The actor of each procedure step is one of the permission column names, and the step's links exist
- Requirement detail ids are RD-62 or higher and do not repeat, the English and Japanese texts are both present, and `from` has at least one entry, all of which are rows in the seven lists
- For non-functional requirements: the id, kind, English and Japanese texts, and the form of the IPA item number; the files and jobs used for verification exist; and the links are rows in the seven lists or requirement details and do not point to the requirement itself
- Each location field has a marker next to it

## The site page

For the introduction site, `site/build.sh` copies `index.html` to `site/public/requirements/index.html` after the Zensical build. While copying, `details.ts` adds the requirement details as the 「要件詳細」 view, and `nonfunctional.ts` adds the non-functional requirements list as the 「非機能要件」 view (they are not put into `index.html` itself). Requirements (Japanese) in the English nav and 要件一覧 in the Japanese nav point here.

The page does not contain secrets, people's names, or email addresses.
