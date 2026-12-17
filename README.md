# writing-habit

![Version](https://img.shields.io/static/v1?label=writing-habit-el&message=0.1.0&color=brightcolor)
[![CI](https://github.com/MooersLab/writing-habit-el/actions/workflows/test.yml/badge.svg)](https://github.com/MooersLab/writing-habit-el/actions/workflows/test.yml)
[![License: GPL v3+](https://img.shields.io/badge/License-GPL%20v3%2B-blue.svg)](LICENSE)
[![Emacs](https://img.shields.io/badge/Emacs-29.1%2B-7F5AB6.svg?logo=gnuemacs&logoColor=white)](https://www.gnu.org/software/emacs/)
<!-- [![MELPA](https://melpa.org/packages/writing-habit-badge.svg)](https://melpa.org/#/writing-habit) -->

Track and compare planned versus actual academic writing effort, without leaving Emacs.

`writing-habit` is the Emacs Lisp companion to [writing-schedule.el](https://github.com/MooersLab/writing-schedule) and a port of the Python [writing-habit](https://github.com/MooersLab/writing-habit) package. `writing-schedule` builds a weekly plan; `writing-habit` records what you actually did and shows you the gaps. It records self-reported effort, not verified focus. The user is responsible for the data's accuracy.

The three stages share one SQLite database defined in `schema.sql`, the single contract between them:

- **plan** turns a weekly plain-text table into planned blocks, reusing the parser inside `writing-schedule.el` so the plan and the schedule never drift into two dialects.
- **track** records the effort you actually spent, from a CSV, an ICS calendar, by hand, or harvested from your own org-clock entries.
- **compare** reports the gap between plan and performance, as an org buffer, an optional plot, or a self-contained HTML dashboard.

Because the schema is the contract, this package writes the same database the Python package does, so either tool can read what the other recorded.

![The plan, track, and compare stages read and write one shared SQLite database](assets/images/architecture.png)

## Screenshots

The weekly HTML dashboard, with a light and a dark theme:

![The weekly dashboard in the light theme](assets/images/dashboard-light.png)

![The weekly dashboard in the dark theme](assets/images/dashboard-dark.png)

The weekly report from the compare stage, an Org document shown here after export to PDF:

![The weekly report: planned versus actual minutes per project, per activity, and per risk class, and the current streak](assets/images/report.png)

The optional planned-versus-actual chart from the compare stage:

![Planned versus actual](assets/images/plot.png)

The history of adherence across weeks, here over twelve weeks of made-up sessions:

![Five panels of weekly adherence: overall, the mean per project, and the generative, editing, and support activities](assets/images/history.png)

## Why an Emacs version

Two reasons. First, most of the intended audience already drafts inside Emacs with org-mode, so a tool that records effort without leaving the editor removes the friction that kills self-tracking. Second, Emacs already measures writing time through org-clock, so the track stage can harvest real clocked minutes instead of asking you to retype them. That org-clock harvest is the one capability the Python version cannot offer.

## Features

- A plan importer that reuses the real `writing-schedule.el` parser, so a weekly table loads into the database exactly as the schedule reads it.
- Four ways to record actual sessions: by hand, from the tracking CSV, from an ICS calendar, and by harvesting completed org-clock entries. The ICS reader uses the bundled `icalendar.el`, so it needs no third-party package.
- A comparison layer over SQL views: planned versus actual per project with adherence, the activity balance from Rule 2, the barbell split from Rule 6, the risky prospecting on writing projects that are on no list, and the current streak of consecutive writing days.
- A weekly report rendered as an Org document, with booktabs tables and captions, so it folds, exports to a clean PDF, and pastes into a log with no conversion.
- An optional planned-versus-actual bar chart, embedded in the report as an Org Babel Python block or written directly to a PNG for batch use.
- A self-contained HTML dashboard with two panels: the week's planned schedule as a time-by-day grid colored by activity, and the planned-versus-actual comparison as tiles, per-project meters, the activity balance, and the barbell split. Once the record holds them, it adds the personal bests, the share of the plan kept in weeks with the coach and without it, and the done list with the outcome of every planned block. It has light and dark themes, needs no server, and matches the Python dashboard byte for byte.
- A schedule-code decoder that reads a compact file name such as `4gAAeAsA-gWW.org` and checks its project letters against a table legend.
- A cross-week history of adherence, as a text table identical to the Python output, as an org table, and as a five-panel plot.
- A minor mode for editing the weekly table, with clash and free-time tints, code completion, and commands that insert and move blocks and projects while keeping the file intact.
- The coach's planning checks and helpers from the Python port, with the same rules and the same plain notes. They check deadline coverage, match blocks to an energy profile, rescue missed blocks or let them go, capture a stray thought to the grasscatcher, suggest a number for a new project, triage the projects carried into a new semester, find stuck projects, ask why each missed block was missed, and draft the Monday and Friday messages for a partner and a semester review for an annual report. Plan next week from progress shares the week's hours among the checked projects of the progress table by their weights, never more than a project has left, and places the blocks in the hours the energy profile rates best for new writing; unchecking a project and updating shares the hours again, and the boxes carry over to next week. Rank orders the grasscatcher by the nearest deadline and the minutes planned. Size this week's plan suggests the median of the minutes you actually wrote in recent comparable weeks; Read my weeks names the two groups of weeks whose share kept differs most from your overall share and proposes one change; and a comparison reports the share kept in weeks with the coach and without it. The software computes every proposal. A local model, when `writing-habit-coach-use-model` allows it, only rewrites the note, and a note that contains a number that the facts do not include is replaced with the plain one.
- Two dashboards of the open week, the twins of two views of the Python window. The hour view lays the blocks out as one row per hour and one column per day, each project in its own color, so free hours and breaks show at a glance, and RET on a block jumps to its cell. The progress dashboard reads the `progress` table at the end of the week file and draws one bar per unfinished project: the whole bar is the estimate, the filled part the hours spent, the light part the hours left, and the days to the deadline follow the bar. It fills the hours spent from the `zTimeSpent` table in mytime.db, reads only the tracker, and highlights a checked project whose weight is above 0.85. Both ports read and write the same table.
- A Pomodoro timer in the mode line, the twin of the Python one. It splits the block under way, or the block at point, into Pomodoros with short breaks and a long break at the end of the cycle, fitting as many as the block holds, ticks and buzzes if you like, and counts the Pomodoros finished each day. At 11:59 PM, it writes the day's total to `zzPomCount` in mytime.db (one row per day) and marks the day as missed the next time it runs. It writes only to a table of its own shape and never to `zTimeSpent`. `C-c C-; j` starts or pauses it, `C-c C-; J` stops it, and `writing-habit-pomodoro-mode` adds the hotkeys `C-s-p` and `C-s-s`, Control-Command-P and S on a Mac.
- Every stage is an interactive command, gathered under one menu that also runs the `writing-schedule.el` commands, and every stage is also a batch subcommand, so the toolkit runs from a shell or a Makefile the same way the Python command-line interface does.

## Requirements

- GNU Emacs 29.1 or newer, built with SQLite support. The package checks `sqlite-available-p` and reports a clear message when SQLite is missing.
- `transient` 0.4 or newer, which ships with Emacs 28 and later.
- `writing-schedule.el` 0.3.1 or newer (0.5.0 or newer to read the digit project codes 0 to 9, and 0.6.0 or newer to read project tables in columns), for `plan import`, the table editing mode, and the scheduler groups of the menu. The tracker commands load it lazily, so they still run without it.
- Optional: `python3` with `matplotlib`, needed only for the comparison plot. The HTML dashboard is pure Emacs Lisp and needs no Python.

## Installation

### MELPA

Once the package is accepted on [MELPA](https://melpa.org), install it with the built-in package manager:

```
M-x package-install RET writing-habit RET
```

With `use-package`:

```elisp
(use-package writing-habit
  :ensure t
  :commands (writing-habit writing-habit-initdb))
```

### From the repository

Clone the repository and put it on your load path:

```elisp
(add-to-list 'load-path "/path/to/writing-habit-el")
(require 'writing-habit)
```

Or with `use-package` and a version-controlled checkout on Emacs 30 or newer:

```elisp
(use-package writing-habit
  :vc (:url "https://github.com/MooersLab/writing-habit-el" :rev :newest)
  :commands (writing-habit writing-habit-initdb))
```

To enable `plan import`, also install `writing-schedule.el` and make sure it is on the load path.

## Quick start

Open the menu with `M-x writing-habit` and work down it, or run the commands directly.

![The weekly loop: seed the database once, import the plan, track sessions through the week, and compare at the end](assets/images/workflow-loop.png)

1. Create a database. `M-x writing-habit-initdb` prompts for a file name and seeds the schema.
2. Import a weekly plan. `M-x writing-habit-plan-import-file` reads a filled `writing-schedule` table for a week.
3. Record actual sessions. Use `M-x writing-habit-track-add-to-file` for a quick end-of-day entry, `writing-habit-track-import-csv-file` for the tracking CSV, `writing-habit-track-import-ics-file` for a calendar, or `writing-habit-track-harvest-clock-file` to pull in completed org-clock entries.
4. Review the week. `M-x writing-habit-report-week` opens the comparison as an org buffer, and `M-x writing-habit-dashboard` writes the HTML dashboard and opens it in a browser.

## The command menu

`M-x writing-habit` opens a menu with one group per stage of the weekly loop, the same groups as the tabs of the Python package's graphical interface. Each group opens a form whose options mirror the command line, seeded with the database you used last and with today's week. Every run is logged as the equivalent `writing-habit` or `writing-schedule.sh` line, and a file that a command writes is shown at once. See `docs/menu.md`.

```
writing-habit   database: ~/habit.db
  Scheduler        Tracker          Across weeks          Session
  s  Schedule      p  Plan          h  History            l  Show the log
  g  Generate      t  Track         x  Context
  S  Sheets        c  Compare       n  Seasons and names
```

The menu at work: import the week's sessions from the Track form, then compare the plan with the week you had.

![The command menu: the Track form imports a CSV, the log shows the shell lines, and the Compare form opens the weekly report](assets/images/menu.gif)

## Editing the weekly table

An org file whose name is a schedule code, such as `4gAeA-gW.org`, opens in `writing-habit-table-mode`. 
A lowercase letter before a code, as in `eA`, sets that block's activity, and a legend tag such as `E: email @support` sets a project's default. 
Each filled cell is tinted by its activity. 

Clash cells turn red, and when the  point (i.e., the cursor) is in a block's Time column, every block whose range doesn't overlap it turns yellow. 
A completed day cell shows the legend codes, and the echo area names the project, due date, and risk of the code at the point. 

![The table mode: activity tints, the echo area, the yellow free-time rows, an inserted block, code completion, a red clash, the week report, and a block moved into the next section](assets/images/table-mode.gif)

`M-<up>` and `M-<down>` move a block or a legend entry.
`C-c C-;` opens a menu that inserts blocks with a suggested time range, deletes a block or a legend entry, moves the section activities into the cells, inserts projects with the next free code (a single letter, then a digit `0` to `9`, then `AA`, `AB`, and so on, so the legend can hold 712 projects).
The package asks for each project's name and `YYYY-MM-DD` deadline, sorts the legend by project number, splits old descriptions into a project and a deadline, copies a project from the semester lists that follow the weekly table into this week's legend, marks a current-semester project completed, renames the file to its canonical code, and reports the name, clashes, totals, and legend of the week. 

The menu's Coach column runs the planning checks and helpers on the open week/
The menu's Views column opens the hour view (`h`) and the progress dashboard (`g`), updates the hours spent (`U`), and adds the current list's projects to the progress table (`A`). 

![The hour view, the jump from a block to its cell, the progress dashboard, and the Pomodoro timer in the mode line](assets/images/views.gif)

Each edit rewrites one line of the file, and each move swaps lines, so the scheduler reads the file as the editor shows it. See `docs/table-mode.md`.

## Command reference

| Command | What it does |
|---|---|
| `writing-habit` | Open the command menu |
| `writing-habit-initdb` | Create the schema and seed the activities in a database |
| `writing-habit-plan-import-file` | Load a weekly `writing-schedule` table for a week |
| `writing-habit-track-add-to-file` | Add one session by hand |
| `writing-habit-track-import-csv-file` | Import the tracking CSV |
| `writing-habit-track-import-ics-file` | Import an actuals calendar |
| `writing-habit-track-harvest-clock-file` | Harvest completed org-clock entries |
| `writing-habit-track-sync-mytime-file` | Copy timed sessions from a mytime.db time-tracking database |
| `writing-habit-report-week` | Show the weekly comparison as an org buffer |
| `writing-habit-dashboard` | Write and open the HTML dashboard |
| `writing-habit-seasons` | Write and open the seasons dashboard, grouped by month, context, and schedule |
| `writing-habit-history` | Show the weekly adherence history as an org buffer |
| `writing-habit-context-set-interactive` | Tag a week with an event context |
| `writing-habit-name` | Decode a schedule code and check it against a legend |
| `writing-habit-table-mode` | Edit a weekly table with live checks |
| `writing-habit-dispatch-preview` | Show a written file the way its kind deserves |
| `writing-habit-checks-coverage` | Offer a block to each project due soon with no block left this week |
| `writing-habit-checks-energy` | Offer swaps for blocks whose hours do not suit their kind of writing |
| `writing-habit-checks-energy-show` | Show the energy profile as a grid |
| `writing-habit-checks-energy-from-reviews` | Set the energy profile from focus ratings |
| `writing-habit-checks-rescue` | Offer make-up slots for missed blocks, or say to let them go |
| `writing-habit-helpers-capture` | File a thought in plain words on the grasscatcher |
| `writing-habit-helpers-number-project` | Suggest a free number beside related projects |
| `writing-habit-helpers-triage-carried` | Suggest keeping, deferring, or dropping each carried project |
| `writing-habit-helpers-find-stuck` | Name the projects whose objectives keep going unmet |
| `writing-habit-checks-misses` | Ask one question about each missed block and save the answers |
| `writing-habit-checks-plan-message` | Draft the Monday message that tells a partner the week's plan |
| `writing-habit-checks-partner` | Draft the weekly summary for an accountability partner |
| `writing-habit-checks-semester` | Draft a semester narrative for an annual faculty report |
| `writing-habit-hours` | Show the open week as a grid of hours by day |
| `writing-habit-pomodoro-start` | Start, pause, or resume the Pomodoro timer |
| `writing-habit-pomodoro-stop` | Stop the Pomodoro cycle |
| `writing-habit-pomodoro-record-today` | Write today's Pomodoro count to the database now |
| `writing-habit-pomodoro-mode` | Show the timer in the mode line, record each day's count at 11:59 PM, and bind the hotkeys |
| `writing-habit-progress` | Show the progress dashboard of the unfinished projects |
| `writing-habit-progress-update` | Fill Hours spent in the progress table from mytime.db |
| `writing-habit-progress-seed-command` | Add the current list's numbered projects to the progress table |
| `writing-habit-progress-plan-next-week` | Share next week's hours among the checked projects by weight and place them by energy |
| `writing-habit-insights-rank` | Suggest an order for the grasscatcher tasks, and use it when accepted |
| `writing-habit-insights-size-week` | Suggest how many minutes to plan this week from the weeks you kept |
| `writing-habit-insights-read-weeks` | Name the two strongest patterns across weeks and one change to the template |
| `writing-habit-insights-compare-coach` | Compare the share of the plan kept in weeks with the coach and without it |

## Batch use from a shell

The package has a batch entry point, so it runs from a shell or a Makefile the way the Python command-line interface does. Plan import additionally needs `writing-schedule.el` on the load path.

```sh
emacs --batch -l writing-habit -f writing-habit-batch initdb --db habit.db
emacs --batch -l writing-habit -f writing-habit-batch \
      plan import my-week.org --week 2026-01-19 --db habit.db
emacs --batch -l writing-habit -f writing-habit-batch \
      track import actuals.csv --format csv --db habit.db
emacs --batch -l writing-habit -f writing-habit-batch \
      track import actuals.ics --format ics --db habit.db
emacs --batch -l writing-habit -f writing-habit-batch \
      track sync ~/6003TimeTracking/cb/mytime.db --db habit.db --dry-run
emacs --batch -l writing-habit -f writing-habit-batch \
      track add --day 2026-01-19 --project A --minutes 75 --category generative --db habit.db
emacs --batch -l writing-habit -f writing-habit-batch compare --week 2026-01-19 --db habit.db
emacs --batch -l writing-habit -f writing-habit-batch \
      compare --week 2026-01-19 --plot week.png --db habit.db
emacs --batch -l writing-habit -f writing-habit-batch \
      dashboard --week 2026-01-19 --out week.html --db habit.db
emacs --batch -l writing-habit -f writing-habit-batch \
      context set --week 2026-02-02 --tag teaching --db habit.db
emacs --batch -l writing-habit -f writing-habit-batch \
      history --from 2026-01-01 --to 2026-06-30 --plot trend.png --db habit.db
emacs --batch -l writing-habit -f writing-habit-batch seasons --out seasons.html --db habit.db
emacs --batch -l writing-habit -f writing-habit-batch name 4gAAeAsA-gWW --table my-week.org
```

## Recording actual sessions

The CSV template has the columns `date, start, end, minutes, project_code, category, note`. Enter either a start and an end time or a minutes value. Excel and Google Sheets both export CSV, so you do not need any extra dependencies.

For calendar tracking, keep actuals in their own ICS calendar. Put the legend code in the event summary in brackets, for example `[A] DNPH1 docking`, and the activity in the categories field. Local floating times import as written, with no timezone shift.

For org-clock harvesting, tag the heading with a project code in brackets and an activity, for example:

```org
** [A] DNPH1 docking :generative:
:LOGBOOK:
CLOCK: [2026-01-19 Mon 04:00]--[2026-01-19 Mon 05:30] =>  1:30
:END:
```

The harvest is idempotent, so running it again over the same clocks inserts nothing new.

To bring in sessions from a mytime.db time-tracking database, run `M-x writing-habit-track-sync-mytime-file`, or `track sync` from a shell. Each week's legend maps the tracker's four-digit project numbers to codes, and a rerun updates rows instead of duplicating them. See `docs/tracking-formats.md`.

The sync also labels risky prospecting. A session on a writing project in the tracker but on neither the week's legend nor the semester lists stays under its directory name and is flagged. Such exploratory work has a high risk of being abandoned for lack of time. The plan comparisons leave it out, and the dashboard and the org report give it a section of its own, with the weeks each project has gone unplanned. `writing-habit-track-prospect-ranges` sets which project numbers count as writing projects, `0000-1999,2100-5999` by default, and `--prospect-range none` turns the label off for one run:

```sh
emacs --batch -l writing-habit -f writing-habit-batch \
      track sync ~/6003TimeTracking/cb/mytime.db --db ~/org/writing-habit.db --prospect-range none
```

Add a project worth keeping to a semester list and block time for it. The next sync counts it as planned work and clears the label.

## Marking safe and speculative projects

To drive t (e.g. the barbell view, add a risk tag to the end of a legend description in the weekly table, in either the org-tag form `:safe:` or the parenthesis form `(safe)`. 
The two tags are `:safe:` and `:risky:`, and `:risky:` names the class the database calls `speculative`. 
Support is an activity category, not a risk class, so a support time block carries no risk tag.

```org
| A: DNPH1 docking :safe:      |  |  |  |  |  |
| W: 2026words :risky:   |  |  |  |  |  |
```

Inside a table cell, `:safe:` is literal text, because org reads `:tag:` syntax only on headlines, so it does not affect the table or its export. The plan importer strips the tag before storing the description.

## Schedule-code file names

You can name a weekly table with a compact code that encodes the whole week, for example `4gAAeAsA-gWW.org`. 
Lowercase letters are activities (`g` generative, `e` editing, `s` support), uppercase letters and single digits are projects (one character is one block), and a digit before the first activity letter of a group is the count of consecutive days. A hyphen separates day groups, and `o` is an open day. 
The full specification is in `docs/table-file-naming-rules.org`.

![The schedule code 4gAAeAsA-gWW decoded into a week of writing blocks](assets/images/schedule-code.png)

```
M-x writing-habit-name RET 4gAAeAsA-gWW RET
```

With a prefix argument, the command also prompts for a table file and checks the code's project letters against that table's legend. This command needs no database and no third-party package.

## Data model and interoperability

Everything the three stages share lives in `schema.sql`: two reference tables for the activities and projects, fact tables for planned blocks and actual sessions, tables for the week's metadata, the block objectives, the reviews, and the coach's log, generated columns for the block duration and the week's Monday, and thirteen views. 
The database is portable, so a session written here reads identically through the Python package, and vice versa, because neither port owns the schema. 
When the schema changes, it changes in `schema.sql`, and both ports pick it up.

![The shared schema: eleven tables and thirteen views](assets/images/schema-er.png)

Because Emacs runs only the first statement of a multi-statement string through `sqlite-execute`, `writing-habit-db-init` splits the schema into statements before running them. 
The schema's string literals contain no semicolons, so the split is safe.

## Configuration

| Variable | Default | Meaning |
|---|---|---|
| `writing-habit-db-schema-file` | `schema.sql` beside the package | Path to the shared schema |
| `writing-habit-track-prospect-ranges` | `"0000-1999,2100-5999"` | Project numbers whose work on no list is labeled risky prospecting; an empty string turns the label off |
| `writing-habit-report-python` | `"python3"` | Interpreter for the optional plots |
| `writing-habit-default-db` | nil | Database that seeds the forms of the menu |
| `writing-habit-dispatch-auto-preview` | t | Show the main file a command writes |
| `writing-habit-table-mode-auto` | t | Turn on the table mode in schedule-code files |
| `writing-habit-table-mode-prefix` | `"C-c C-;"` | Key of the table menu |
| `writing-habit-menu-text-scale` | 2.0 | Size of the menu text, as a multiple of the default font |
| `writing-habit-coach-use-model` | nil | Let the checks ask the local model to word their notes |
| `writing-habit-coach-ai-off` | nil | Mark an AI-off week, in which the coach stays quiet |
| `writing-habit-checks-energy-file` | `writing-habit-energy.json` in `user-emacs-directory` | The energy profile, in the Python port's JSON form |
| `writing-habit-checks-coverage-days` | 28 | Days ahead in which a deadline counts as soon |
| `writing-habit-checks-semester` | nil | The semester to review, as name, start, and end |
| `writing-habit-helpers-projects-root` | `"~"` | Folder of the numbered project folders |

Set them through `M-x customize-group RET writing-habit RET` or in your init file.

## Development

The package is split into focused files, all loaded by the `writing-habit.el` aggregator:

| File | Role |
|---|---|
| `writing-habit-db.el` | Connect, initialize, project and category rows |
| `writing-habit-name.el` | Decode a schedule code and check it against a legend |
| `writing-habit-plan.el` | Parse a weekly table through `writing-schedule.el` |
| `writing-habit-track.el` | Manual, CSV, ICS, and org-clock capture |
| `writing-habit-compare.el` | Run the comparison views and the streak |
| `writing-habit-report.el` | Render the org report and the optional plot |
| `writing-habit-dashboard.el` | Render the HTML dashboard |
| `writing-habit-history.el` | Cross-week adherence history |
| `writing-habit-table.el` | The weekly table as an editable document, with no buffer |
| `writing-habit-table-auto.el` | Turn on the table mode by file name |
| `writing-habit-table-mode.el` | The minor mode for editing the weekly table |
| `writing-habit-dispatch.el` | The command menu, its log, and the previews |
| `writing-habit.el` | Interactive commands and the batch entry point |

The tests use ERT. Run them and a warnings-as-errors byte-compile from the repository root:

```sh
make test
make compile
```

The plan-import tests need `writing-schedule.el`. Point `WRITING_SCHEDULE_DIR` at its checkout to include them; otherwise those tests skip themselves.

```sh
make test WRITING_SCHEDULE_DIR=/path/to/writing-schedule
```

One test reads a committed fixture, a database built by the Python port, back through this package so the two ports stay in step. The history text is compared byte for byte with the Python output, and `test/parity/run.sh` compares the table model with the Python one for every shipped table.

```sh
make parity WRITING_SCHEDULE_DIR=../writing-schedule PY_DIR=../writing-habit WSPY_DIR=../writing-schedule-py
make checkdoc
make lint
```

The animations in this README are recorded from a GUI Emacs by `tools/gifs/record.el` and assembled by `tools/gifs/assemble.py`. Run `make gifs` to record them again after a change to the interface. See `tools/gifs/README.org`.

## Relationship to the other packages

- [writing-schedule.el](https://github.com/MooersLab/writing-schedule) builds the weekly plan and exports it to iCalendar. `writing-habit` reuses its parser for the plan stage.
- The Python [writing-habit](https://github.com/MooersLab/writing-habit) package is the twin of this one. It shares the schema and the schedule-code specification, so the two interoperate on one database file and produce byte-identical dashboards.

## Contributing

We welcome bug reports, feature ideas, and pull requests. See [CONTRIBUTING.md](CONTRIBUTING.md) for the development setup, the test commands, the coding conventions, and the interoperability contract with the Python package. 
Continuous integration runs `make compile` and `make test` across several Emacs versions on every pull request.

## Status

Under active development, and not yet on MELPA. The interfaces may still change.

## License

The source code is licensed under the GNU General Public License, version 3 or
any later version (GPL-3.0-or-later), the license used by Emacs itself and by
`writing-schedule.el`, which this package requires. See [LICENSE](LICENSE).

The figures are licensed under the Creative Commons Attribution 4.0
International License (CC BY 4.0). This covers the images in `assets/images/`,
their copies in `docs/imgs/`, and the Graphviz sources in `assets/diagrams/` and
`docs/_diagrams/`. Each of those directories holds the license text, and
`assets/images/NOTICE` gives the title and a suggested attribution for every
image.

The Python twin, `writing-habit`, remains under the MIT License. The shared
`schema.sql` is the same file in both repositories and is offered under either
license.

## Sources of funding

- NIH: R01 CA242845
- NIH: R01 AI088011
- NIH: P30 CA225520 (PI: R. Mannel)
- NIH: P20 GM103640 and P30 GM145423 (PI: A. West)

## Author

Blaine Mooers, Department of Biochemistry and Physiology, University of Oklahoma Health Campus, blaine-mooers@ou.edu.
