# cluster-track

A Flutter app that tracks the time you spend on your tasks and shows statistics.

## Run it

You need Flutter 3.35 or newer (`flutter --version`).

```bash
cd cluster-track
bash tool/setup.sh  # first time only: platform folders, packages, tests
flutter run         # choose a phone, emulator, Chrome or macOS
```

`setup.sh` runs `flutter create` to generate the `android/`, `ios/`, `web/` and
`macos/` folders. It keeps the code that is already here.

## What it does

| Area | Features |
|---|---|
| Tasks | Create, edit, archive and delete; colour, icon and daily goal. Starts with Research, Development, Business and Job Interview |
| Tracker | One-tap start/stop, one timer at a time, live clock, note, correct a late start, discard. The timer keeps counting after the app is closed |
| History | Sessions by day, filter by task, add forgotten time, edit, swipe to delete with undo |
| Statistics | Day / week / month / all time; total, average, sessions, longest, active days, streak; activity chart, share by task, goal progress |
| Task page | Today, week, month and all-time totals, last 7 days, recent sessions |
| Settings | Week start (Sat/Sun/Mon), copy history as CSV, restore archived tasks |

## Rules

- Starting a task stops and saves the one that was running.
- Sessions under 5 seconds are not saved.
- Sessions cannot overlap or be longer than 24 hours when entered by hand. A
  live timer you forget to stop keeps counting; fix it by editing the session.
- Statistics split a session that crosses midnight between both days. History
  lists it under the day it started.

## Data

Everything stays on the device (`shared_preferences`). There is no account,
sync or notification. Uninstalling the app or clearing browser data deletes it.
The CSV copy is for spreadsheets and cannot be imported back.

## Code

```
lib/
  models/   Task, TimeEntry, RunningTimer, saved document
  logic/    date ranges, statistics, formatting, CSV (plain Dart)
  data/     storage interface and shared_preferences implementation
  state/    TrackerStore: all rules and saving
  ui/       screens and widgets (charts are drawn by the app itself)
test/       logic, store and screen tests
```

Run the checks with `flutter analyze` and `flutter test`.

## Note for Flutter 3.50 and newer

Flutter 3.50 deprecated `package:flutter/material.dart`, so `flutter analyze`
shows one "deprecated" info per UI file. The imports are kept so the app also
works on older versions. To move to the new package:

```bash
flutter pub add material_ui
dart fix --apply --code=migrate_design_widgets
```
