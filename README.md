# Flodo Task Manager — Take-Home Assignment

A polished, production-quality Flutter task management app built for the Flodo AI engineering assessment.

---

## Track & Stretch Goal

- **Track B: Mobile Specialist** — Flutter frontend with local SQLite persistence, no backend required.
- **Stretch Goal: Debounced Autocomplete Search** — 300ms debounced search with inline text highlighting of matching substrings.

---

## Features

### Core (All required features implemented)

| Feature | Details |
|---|---|
| **Task Model** | Title, Description, Due Date, Status (To-Do / In Progress / Done), Blocked By |
| **CRUD** | Create, Read, Update, Delete — all fully functional |
| **Main List View** | All tasks displayed; blocked tasks visually greyed out with lock badge |
| **Task Form** | Full creation & editing screen with validation |
| **Drafts** | Title + description persisted via `shared_preferences`; survives app backgrounding or back-swipe |
| **Search** | Live text search on task titles (debounced 300ms) |
| **Filter** | Filter chips for All / To-Do / In Progress / Done |
| **2-Second Simulated Delay** | On all Create & Update operations; UI shows loading spinner, Save button disabled |

### Stretch Goal — Debounced Autocomplete Search

- Input is debounced with a 300ms `Timer` (not just throttled — the timer resets on each keystroke)
- Matching substring in each task title is highlighted with an amber background + bold text using a custom `_HighlightedText` widget that builds `TextSpan` trees
- Clear button appears in search field when text is present

### Bonus UX

- **Progress ring** in the header showing % of tasks completed
- **Overdue badge** in red on tasks past their due date
- **Drag-to-reorder** task list (order persisted to SQLite)
- **Strikethrough** on Done task titles
- **Blocked task banner** showing the blocking task's name
- Smooth animated transitions for status chip colors, card opacity
- Full dark theme with Syne + DM Sans font pairing

---

## Setup Instructions

### Prerequisites

- Flutter SDK `>=3.0.0` ([Install Flutter](https://docs.flutter.dev/get-started/install))
- Dart `>=3.0.0` (included with Flutter)
- Android Studio / Xcode, or a connected device / emulator

### Steps

```bash
# 1. Clone the repository
git clone https://github.com/mrinmoyBytes/flodo-task-app.git
cd flodo-task-app

# 2. Install dependencies
flutter pub get

# 3. Add fonts (see note below)
#    Place the following font files in assets/fonts/
#    Syne: Regular, Medium, SemiBold, Bold, ExtraBold
#    DM Sans: Regular, Medium, Italic
#    Download from: https://fonts.google.com/specimen/Syne
#                   https://fonts.google.com/specimen/DM+Sans

# 4. Run the app
flutter run

# Or build for release
flutter build apk --release        # Android
flutter build ios --release        # iOS (requires macOS + Xcode)
```

> **Font note:** The app uses Google Fonts (Syne & DM Sans). If you prefer to skip local font setup, you can swap the font declarations in `pubspec.yaml` and `app_theme.dart` to use the `google_fonts` package instead — just run `flutter pub add google_fonts` and update the `fontFamily` strings.

### Running on Android Emulator (quick start)

```bash
flutter emulators --launch <emulator_id>
flutter run
```

---

## Project Structure

```
lib/
├── main.dart                    # App entry, Provider setup
├── models/
│   └── task.dart                # Task data model + TaskStatus enum
├── providers/
│   └── task_provider.dart       # State management (ChangeNotifier)
├── screens/
│   ├── home_screen.dart         # Main list view
│   └── task_form_screen.dart    # Create / Edit form
├── theme/
│   └── app_theme.dart           # Full theme definition
├── utils/
│   └── database_helper.dart     # SQLite CRUD via sqflite
└── widgets/
    └── task_card.dart           # Task card + status chips + highlights
```

---

## Architecture Decisions

### State Management: `provider`
Chose `provider` (ChangeNotifier) over Riverpod or Bloc because it's the Flutter team's recommended approach for projects of this scope — clean, testable, and avoids boilerplate overhead. `TaskProvider` is a single source of truth for tasks, search state, filter state, and draft text.

### Local DB: `sqflite`
SQLite via `sqflite` gives us a real relational store with atomic batch operations (used for drag-to-reorder `sort_order` updates). Hive would have been faster to set up but offers less structured querying.

### Draft Persistence: `shared_preferences`
Drafts (title + description) are written on every keystroke via a `TextEditingController` listener. They survive process kills, not just backgrounding. On create screen mount, drafts are loaded before showing the form (guarded by `_draftLoaded` bool).

### Debounce: `dart:async Timer`
The search debounce uses a manual `Timer` reset pattern — cancel + restart on each keystroke — giving exactly 300ms of idle time before filtering fires. This is more precise than packages and zero-dependency.

### 2-Second Delay Simulation
`await Future.delayed(const Duration(seconds: 2))` inside `addTask` and `updateTask` in the provider. The UI sets `_isSaving = true` before calling the provider method, which disables the Save button and replaces it with a loading indicator. The button cannot be double-tapped because it checks `if (_isSaving) return`.

---

## AI Usage Report

This project was built with assistance from Claude (Anthropic).

### Most Helpful Prompts

- **"Build a Flutter Task Management app following this spec exactly — Track B. Prioritize clean architecture, no errors, and production-quality dark UI."** → Generated the full file scaffold, provider logic, and theme in one pass.

- **"Write a `_HighlightedText` widget that builds TextSpan trees to highlight a matching substring without any regex, case-insensitive."** → Produced the exact `TextSpan` tree implementation used in `task_card.dart`.

- **"How do I implement a debounced search in Flutter without a package, just dart:async?"** → Gave the `Timer` cancel-and-restart pattern used in `home_screen.dart`.

### Where AI Was Wrong / Hallucinated

- **`copyWith` with nullable fields**: Claude's first attempt at `Task.copyWith()` for `blockedById` (a nullable `String?`) used a normal default argument (`blockedById = this.blockedById`), which meant you could never explicitly set it back to `null`. The fix was the sentinel pattern (`const Object _sentinel = Object()`), which lets callers distinguish "not provided" from "explicitly null". I caught this by testing the "remove blocker" flow in the edit screen.

- **`ReorderableListView` index off-by-one**: Claude generated `onReorder` without the standard `if (oldIndex < newIndex) newIndex--` correction needed when moving items downward. The list would silently misplace tasks. Fixed by adding that guard in `task_provider.dart`.

---

## Dependencies

| Package | Version | Use |
|---|---|---|
| `provider` | ^6.1.1 | State management |
| `sqflite` | ^2.3.0 | Local SQLite database |
| `path` | ^1.8.3 | DB file path resolution |
| `shared_preferences` | ^2.2.2 | Draft persistence |
| `intl` | ^0.19.0 | Date formatting |
| `uuid` | ^4.3.3 | Unique task IDs |

---

## License

Built for Flodo AI take-home assessment. Not for redistribution.
