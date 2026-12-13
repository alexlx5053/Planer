# Security and Privacy

## What Planer guarantees

| Guarantee | How it is kept |
|---|---|
| No network access | The app's source contains no networking code. `Scripts/privacy_check.sh` runs before every commit and push, searches for `URLSession`, `URLRequest`, `NWConnection`, `WKWebView`, CloudKit and related APIs, and aborts if any of them appear. |
| Data stays on the device | The only storage location is `~/Library/Application Support/Planer/`. There is no sync, no telemetry, no crash reporting and no update check. |
| Only your user can read the data | Folders are created with `700`, files with `600`. Permissions are reapplied on every save and every launch, including backups and exported copies. |
| No data loss from errors | Writes are atomic. A daily backup is made at launch (14 kept). An unreadable file is set aside, not overwritten, and the app loads the most recent readable backup instead. |
| Local notifications only | Habit reminders are local notifications that macOS delivers itself at the set time, with no server and no push service. They contain only the habit's name. macOS asks for permission once, and only when the first reminder is set. It can be turned off at any time in System Settings → Notifications. |
| Text recognition without third parties | "Create from text" uses only Apple's on-device language model or, if it is unavailable, fixed rules. No text is transmitted. |

## Handling external input

Two places accept content from outside:

- **Pasted text** ("Create from text"). It is read, never executed, and its length is limited. Whatever the language model returns is parsed only as JSON and checked against the pasted text: an entry whose title does not occur there is discarded, and the model can neither set nor move a date. Nothing is created without confirmation.
- **Restored backup** (Settings → "Zurückspielen"). The file is decoded only as JSON into the fixed data model; unknown fields are ignored. Oversized files, files without Planer data (such as any other JSON) and backups from a newer version of the app are rejected, and the existing data stays untouched. Before anything is replaced, a separate timestamped copy of the current state is always written (`Backups/dashboard-vor-import-…`, the last 10 are kept), independent of the daily backup. If that copy fails, nothing is replaced.

## What the app does not do

- **No encryption of the data file.** It is protected by file permissions and, if enabled, by FileVault. Anyone with access to the logged-in user account can read it. Turning on FileVault is recommended.
- **No sandbox.** The app is signed locally (ad hoc). It reads and writes only its own data folder and locations you choose yourself when exporting or restoring.
- **System backups.** Time Machine and other backup tools include the data folder like any other. What ends up there is outside the app's control.

## Reporting a vulnerability

Please use **"Report a vulnerability"** under the *Security* tab of this repository (a private report to the maintainers). For anything that is not a security issue, a regular issue is fine.

Please do not paste real data into issues or pull requests, not even as an example. Made-up entries are enough to reproduce a bug.
