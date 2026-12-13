# Planer

**A native macOS planner that keeps every byte on your Mac.**

Appointments, tasks, habits and a class timetable in one window and in the menu bar. Paste an email and Planer turns it into entries using Apple's on-device language model. No account, no cloud, no network access, no telemetry.

![Swift 6](https://img.shields.io/badge/Swift-6-F05138?logo=swift&logoColor=white)
![macOS 14+](https://img.shields.io/badge/macOS-14%2B-000000?logo=apple&logoColor=white)
![No network](https://img.shields.io/badge/network-none-2E7D32)
![Dependencies](https://img.shields.io/badge/dependencies-0-2E7D32)
![License: MIT](https://img.shields.io/badge/license-MIT-blue)

![Day view](docs/tag.png)

> **Note:** The app's interface and its text parser are currently German-only.

## Why Planer

- **Private by construction.** There is nothing to leak because nothing leaves the Mac. The source contains no networking code, and a check script blocks every commit that would add some.
- **Built on Apple's own stack.** Swift 6, SwiftUI and Apple's frameworks only, with zero third-party dependencies. The AI features run on Apple Intelligence, on the device.
- **Fits into the day.** It lives in the menu bar, starts at login, reminds you with standard macOS notifications and understands the text you already have, such as an email or a chat message.
- **Your data stays yours.** One readable JSON file, permissions limited to your user, daily backups, and atomic writes so a crash can't corrupt it.

## Everyday integration

| Where | What it does |
|---|---|
| **Menu bar** | A progress ring shows the day at a glance. A dot appears when a habit is overdue, or when something is still open in the evening. Click it to check off habits, appointments and tasks without opening the window. |
| **Notifications** | Habits can remind you at a set time, but only if they are still open. **Done** in the notification checks the habit off right there. Notifications are local, delivered by macOS itself. |
| **Paste text** | <kbd>⇧⌘V</kbd> turns an email, message or announcement into draft appointments and tasks, with dates, times, durations and deadlines filled in. |
| **Launch at login** | One switch in Settings, using the system's own login item service. |
| **Keyboard** | Every view and every kind of entry has a shortcut (see below). |

## Create entries from text

![Create from text](docs/aus-text.png)

A message like *"The statistics exam takes place on 12 Feb from 10:15 to 11:45, please register by Friday"* (in German) becomes two entries:

- **Statistics exam**: an appointment on 12 February, 10:15–11:45. The year is missing from the text, so Planer picks the next occurrence.
- **Registration**: a task due Friday, recognised from "by Friday".
- In addition, a warning that the exam clashes with a class in the timetable.

Nothing is created until you confirm. Every draft can be edited, switched between appointment and task, or deselected.

### How it works

Small language models understand text well but are unreliable at arithmetic: they drift by a weekday, miss a year boundary or guess a duration. Planer splits the work so that each side only does what it does reliably.

1. **Rules parse instantly.** A dedicated parser recognises German date and time expressions ("12.2.", "nächsten Dienstag", "morgen um 9", "14–16 Uhr", "bis Freitag") and computes day, time, duration and deadline. Drafts appear without delay.
2. **The model names things.** When Apple Intelligence is available (macOS 26), Apple's on-device model reads along. It picks concise titles, separates multiple entries and drops greetings and filler.
3. **Every suggestion is verified.** A title that cannot be found in the pasted text is discarded. The model cannot set or move a date. It answers in a fixed format that is read as data and never executed.
4. **Checked against your calendar.** Each draft is compared with the timetable and existing appointments, and conflicts are shown before anything is created.

Without Apple Intelligence the rules keep working on their own. The feature stays usable, only the titles are plainer. The parser alone is covered by 50 tests.

## Features

- **Day, week and timetable views** of the same entries.
- **Appointments, tasks and habits** with recurrence, check-off, a daily progress ring and a streak.
- **Habits that don't get ignored.** They sit at the top of the day as their own row of tiles. Click anywhere on a tile to check it off. Each habit shows its own streak and the last seven days. An optional time of day (morning, midday, evening) marks habits as overdue once their time has passed.
- **Timetable** with weekly or odd/even-week classes, limited to the semester. Classes aren't checked off and don't count towards any statistic: a day of lectures isn't a half-finished day.
- **Free time at a glance.** When you add an appointment, an occupancy strip shows what is already planned, suggests free slots and warns about overlaps.
- **All appointments** grouped by today, tomorrow, this week and this month, editable in place.
- **Notes**, a scratch pad next to the calendar that isn't tied to any day.
- **Public holidays** for Bavaria, Germany.

| Timetable | Week |
|---|---|
| ![Timetable](docs/stundenplan.png) | ![Week](docs/woche.png) |

## Privacy

| Promise | How it is kept |
|---|---|
| No network access | The app contains no networking code. `Scripts/privacy_check.sh` runs before every commit and push, and rejects `URLSession`, `NWConnection`, `WKWebView`, CloudKit and related APIs. |
| One local file | Everything lives in `~/Library/Application Support/Planer/dashboard.json`, plain JSON that you own. Folders are `700`, files `600`. |
| No data loss | Atomic writes, one backup per day (14 kept), and an extra copy before every restore. An unreadable file is set aside, never overwritten. |
| On-device AI only | Text recognition uses Apple's on-device model or local rules. No API key, no account, no upload. |
| Local notifications | Reminders are scheduled with macOS and contain only the habit's name. Permission is requested only once you set your first reminder. |
| Nothing else | No telemetry, no crash reporting, no update checks. |

Guarantees, handling of external input and known limits are documented in [SECURITY.md](SECURITY.md).

## Build and install

Requirements: macOS 14 or later and the Command Line Tools (`xcode-select --install`). Xcode is not needed. The AI features need macOS 26 with Apple Intelligence turned on.

```bash
./Scripts/install.sh
```

This builds the app, signs it locally (ad hoc) and places it in `/Applications/Planer.app`. If a different app with the same name is already there, the script stops instead of replacing it. Your data is not touched.

Build only:

```bash
./Scripts/build_app.sh
```

Run the tests:

```bash
./Scripts/test.sh
```

## Keyboard shortcuts

| Shortcut | Action |
|---|---|
| <kbd>⌘N</kbd> · <kbd>⌥⌘N</kbd> · <kbd>⌃⌘N</kbd> · <kbd>⇧⌘N</kbd> | New appointment · task · habit · class |
| <kbd>⇧⌘V</kbd> | Create from text |
| <kbd>⌘1</kbd> · <kbd>⌘2</kbd> · <kbd>⌘3</kbd> | Day · week · timetable |
| <kbd>⌘←</kbd> · <kbd>⌘→</kbd> | Back · forward |
| <kbd>⌘T</kbd> | Today |
| <kbd>⇧⌘M</kbd> · <kbd>⇧⌘L</kbd> · <kbd>⇧⌘J</kbd> | Month overview · all appointments · notes |
| <kbd>⌘F</kbd> | Search |
| <kbd>⌘Z</kbd> | Undo delete |

## Architecture

- **Swift 6 and SwiftUI** as a plain Swift package without an Xcode project, built with the Command Line Tools.
- **Apple Foundation Models** for the on-device language model, with a fallback to the rules when it isn't available.
- **UserNotifications** for local reminders and **ServiceManagement** for launch at login.
- **Zero third-party dependencies.**
- **285 automated tests** (Swift Testing) covering logic, storage, backups, import and text recognition.
- **About 12,500 lines of Swift** in three layers:

```
Sources/
  PlanerCore/     Pure logic without UI: model, recurrence, statistics,
                  habits, timetable, text parser. Fully unit-tested.
  PlanerData/     Storage, backups, import, caching.
  Planer/         The SwiftUI app, menu bar, notifications and the
                  language model integration.
  PlanerWidget/   Desktop widget (see "Known limitations").
Tests/            Tests for PlanerCore and PlanerData.
Scripts/          Build, install, test, privacy check.
```

## Known limitations

- **German only** for now: interface, text parser and public holidays (Bavaria).
- **Widget.** The code is complete, but macOS only shows widgets from apps signed with an Apple developer certificate. With ad-hoc signing it stays hidden.
- **No sandbox.** The app is signed locally and runs unsandboxed. It only reads and writes its own data folder and files you pick when exporting or restoring.
- **No sync** between devices. That is by design.

## About

Planer started as a tool for my own day: appointments, tasks, habits and a university timetable in one place, without an account or subscription and without my data leaving the Mac.

Idea, requirements, design and product decisions are mine. The code was written with [Claude Code](https://claude.com/claude-code), an AI coding tool. My role was that of a product owner: defining what the app should and deliberately shouldn't do, using every version in daily life, finding and reporting weaknesses, and making sure privacy and data safety never came second to new features.

**Decisions that shape Planer:**

- **Local instead of cloud.** No network access, no running costs, no dependency on a service, enforced on every commit.
- **AI where it is strong.** The model understands language, the rules do the math. You get the convenience of AI without its typical mistakes.
- **Never lose data.** Every extension so far has carried the existing data over unchanged.
- **Habits deserve attention.** Daily use showed that habits listed below everything else get skipped, so they moved to the top, gained a streak each and learned to remind.
- **Personal data stays out of the repo.** Hooks check every commit and push for paths, email addresses and real entries.

## Contributing

After cloning, install the Git hooks once:

```bash
./Scripts/install_hooks.sh
```

They check before every commit and push that no personal data, paths or email addresses end up in the repository and that the source stays free of networking code. Please use made-up examples in issues and tests, never real entries.

## License

[MIT](LICENSE)
