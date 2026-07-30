# SunFound 🧭

**A Digital Lost & Found Management Platform for Sunway University**

CSC2074 Mobile Application Development — Final Group Project (April 2026 semester).

SunFound lets Sunway University students report lost or found items, browse and
search all community reports, and manage their own submissions — without
repeated visits to the campus security office.

## Features

| # | Feature | Notes |
|---|---------|-------|
| 1 | Secure registration & login | SHA-256 password hashing; role-based (student/admin) routing; session persists across restarts |
| 2 | Home feed | **Lost** / **Found** tabs, newest first, pull-to-refresh |
| 3 | Search & filters | Live keyword search; category chips; show/hide resolved |
| 4 | Report an item (CRUD) | Title, description, category, date, location, colour, up to 5 photos, Lost/Found status |
| 5 | My Reports | Edit, mark resolved, delete (with confirmation) — own reports only |
| 6 | Item details | Photo gallery (swipeable, pinch-to-zoom, Hero animation), all fields, reporter name |
| 7 | Profile | Account details and live activity statistics; logout |
| 8 | Claim Verification MCQ | Finder attaches up to 3 ownership questions; contact e-mail revealed only after a claimant answers all of them correctly |
| 9 | Admin dashboard | Campus-wide stats — totals, recovery rate, top categories/locations, monthly reports chart |
| 10 | Admin moderation | Admins can view and delete any report, any user, any status |

## Tech stack

- **Flutter / Dart** (Material 3, Sunway brand theme sampled from sunwayuniversity.edu.my: navy `#003572`, orange `#F06600`; official university logo on the login screen)
- **provider** — `AuthProvider` (session) + `ReportProvider` (report list) ChangeNotifiers
- **supabase_flutter** — Postgres backend (`users`, `reports`, `claim_questions` tables) and Storage bucket for photos
- **shared_preferences** — persisted login session (stores the logged-in user's id)
- **image_picker** — capturing/selecting report photos, uploaded to Supabase Storage
- **crypto** — SHA-256 password hashing

## Project structure

```
lib/
├── main.dart          # entry point, Sunway theme, centralised route table
├── models/            # AppUser, ItemReport, ClaimQuestion (+ toMap/fromMap)
├── providers/         # AuthProvider, ReportProvider (ChangeNotifier)
├── services/          # AuthService, ReportSupabaseService, ImageStorageService, AnalyticsService
├── screens/           # one file per screen (login … claim quiz, image gallery)
│   └── admin/         # AdminShell, AdminDashboardScreen, AdminModerationScreen
└── widgets/           # ReportCard, StatusBadge, CategoryChip, EmptyState, AppTextField
```

## Getting started

```bash
flutter pub get
flutter run          # Android emulator or physical Android device (API 26+)
```

## Tests

```bash
flutter test         # model and widget tests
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
