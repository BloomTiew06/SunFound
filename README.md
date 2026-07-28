# SunFound 🧭

**A Digital Lost & Found Management Platform for Sunway University**

CSC2074 Mobile Application Development — Final Group Project (April 2026 semester).

SunFound lets Sunway University students report lost or found items, browse and
search all community reports, and manage their own submissions — without
repeated visits to the campus security office.

## Features

| # | Feature | Notes |
|---|---------|-------|
| 1 | Secure registration & login | SHA-256 password hashing; session persists across restarts |
| 2 | Home feed | **Lost** / **Found** tabs, newest first, pull-to-refresh |
| 3 | Search & filters | Live keyword search; category chips; show/hide resolved |
| 4 | Report an item (CRUD) | Title, description, category, date, location, photo, Lost/Found status |
| 5 | My Reports | Edit, mark resolved, delete (with confirmation) — own reports only |
| 6 | Item details | Full photo (Hero animation), all fields, reporter name |
| 7 | Profile | Account details and live activity statistics; logout |
| 8 | Claim Verification MCQ *(optional feature)* | Finder attaches up to 3 ownership questions; contact e-mail revealed only after all are answered correctly |

## Tech stack

- **Flutter / Dart** (Material 3, Sunway brand theme sampled from sunwayuniversity.edu.my: navy `#003572`, orange `#F06600`; official university logo on the login screen)
- **provider** — `AuthProvider` (session) + `ReportProvider` (report list) ChangeNotifiers
- **sqflite** — local SQLite persistence (`users`, `reports`, `claim_questions` with FK cascade)
- **shared_preferences** — persisted login session
- **image_picker + path_provider** — photos copied into permanent app storage
- **crypto** — SHA-256 password hashing

## Project structure

```
lib/
├── main.dart          # entry point, Sunway theme, centralised route table
├── models/            # AppUser, ItemReport, ClaimQuestion (+ toMap/fromMap)
├── providers/         # AuthProvider, ReportProvider (ChangeNotifier)
├── services/          # DatabaseHelper, AuthService, ReportService, ImageStorageService
├── screens/           # one file per screen (login … claim quiz)
└── widgets/           # ReportCard, StatusBadge, CategoryChip, EmptyState, AppTextField
```

## Getting started

```bash
flutter pub get
flutter run          # Android emulator or physical Android device (API 26+)
```

## Tests

```bash
flutter test         # model, service (real SQLite via FFI) and widget tests
flutter analyze      # zero warnings policy (flutter_lints)
```

## Group

| Member | Main role | Supporting role |
|--------|-----------|-----------------|
| *[Member 1]* | Project Manager / Scrum Master | Documentation |
| *[Member 2]* | UI/UX Designer | Flutter Frontend Developer |
| *[Member 3]* | Flutter Frontend Developer | Presentation / Demo Lead |
| *[Member 4]* | Backend / Database Developer | State Management / Architecture |
| *[Member 5]* | Tester / QA Lead | Documentation Lead |
