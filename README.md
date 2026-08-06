# SunFound 🧭

**A Digital Lost & Found Management Platform for Sunway University**

CSC2074 Mobile Application Development — Final Group Project (April 2026 semester).

SunFound lets Sunway University students report lost or found items, browse and
search all community reports, verify ownership before contact details are
shared, and manage their own submissions — without repeated visits to the
campus security office. Admins get a campus-wide analytics dashboard and can
moderate any report.

## Features

| # | Feature | Notes |
|---|---------|-------|
| 1 | Registration & login | SHA-256 password hashing; role-based (student/admin) routing; session persists across restarts via the stored user id |
| 2 | Home feed | **Lost** / **Found** segmented tabs, newest first, pull-to-refresh, 2–3 column responsive grid |
| 3 | Search & filters | Live keyword search (title/description/location/colour); category chips; "Show resolved" toggle |
| 4 | Report an item (CRUD) | Title, description, category, item date, campus location, colour, up to 5 photos (first = cover), Lost/Found status |
| 5 | My Reports | All/Lost/Found filter; edit, mark recovered, delete (with confirmation) — own reports only |
| 6 | Item details | Full-screen swipeable + pinch-to-zoom photo gallery, Hero animation from the feed, all fields, reporter name |
| 7 | Claim Verification MCQ | A *found*-item report can carry up to 3 owner-only questions (4 options each). A claimant must answer all correctly — option order is reshuffled per attempt and a wrong answer never reveals which one — before the finder's e-mail is shown |
| 8 | Report lifecycle | Each report moves through `active → pendingClaim → claimed → returned/closed`; only `active` reports appear in the public feed unless "Show resolved" is on |
| 9 | Profile | Avatar, account details, live per-user stats (total/lost/found/resolved), logout |
| 10 | Admin dashboard | Campus-wide stats: totals, recovery rate, top 5 categories/locations, a 6-month reports bar chart, open abuse-flag count |
| 11 | Admin moderation | Admins can view and delete any report regardless of owner |

Claim attempts (pass/fail, per-question answers, timestamp) are persisted to
the `claims` table and are visible to the report owner and admins on the
item detail screen.

## Tech stack

- **Flutter / Dart**, Material 3, `google_fonts` (Inter) — see `lib/theme/app_colors.dart` for the palette (bright blue primary `#0D6EF5`, lavender image surfaces, soft status-pill tints)
- **provider** `^6.1.2` — `AuthProvider` (session) and `ReportProvider` (report list, filters, mutations), both `ChangeNotifier`
- **supabase_flutter** `^2.9.0` — Postgres backend + Storage bucket for photos (see [Backend](#backend--supabase) below)
- **shared_preferences** `^2.2.3` — persists only the logged-in user's id; profile data is always re-read from Supabase
- **image_picker** `^1.1.2` — camera/gallery capture, uploaded to Supabase Storage
- **crypto** `^3.0.3` — SHA-256 password hashing (plain text is never stored or transmitted for comparison)
- **intl** `^0.20.2` — date formatting
- **device_preview** `^1.2.0` — on-screen phone frame + device selector in debug builds; disabled in release. In release web builds a lightweight custom frame (`_WebPhoneFrame` in `main.dart`) keeps the app from stretching full-width in a desktop browser

## Project structure

```
lib/
├── main.dart                     # entry point, Supabase init, Material theme, named-route table
├── models/
│   ├── app_user.dart              # AppUser, UserRole
│   ├── item_report.dart           # ItemReport, ReportStatus, ReportLifecycle, category/location/colour constants
│   ├── claim_question.dart        # ClaimQuestion (owner-authored MCQ)
│   └── claim.dart                 # Claim (a claimant's quiz attempt)
├── providers/
│   ├── auth_provider.dart         # session state, login/register/logout
│   └── report_provider.dart       # in-memory report list, filters, all CRUD entry points
├── services/                      # data access — one class per concern, talk to Supabase directly
│   ├── auth_service.dart          # login / register / getUserById
│   ├── report_supabase_service.dart  # report + claim_questions + claims CRUD
│   ├── report_image_service.dart  # extra gallery photos (report_images table)
│   ├── image_storage_service.dart # Supabase Storage upload/delete
│   ├── analytics_service.dart     # admin dashboard aggregates
│   └── database_helper.dart       # unused — kept for reference only, see note below
├── screens/                       # one file per screen
│   ├── login_screen.dart / register_screen.dart
│   ├── main_shell.dart            # student bottom-nav shell (Explore/Report/My Reports/Profile)
│   ├── home_feed_screen.dart / my_reports_screen.dart / profile_screen.dart
│   ├── report_form_screen.dart    # shared create + edit form
│   ├── item_detail_screen.dart / image_gallery_screen.dart / claim_quiz_screen.dart
│   └── admin/
│       ├── admin_shell.dart       # admin bottom-nav shell (Dashboard/Moderation/Profile)
│       ├── admin_dashboard_screen.dart
│       └── admin_moderation_screen.dart
├── widgets/                       # shared building blocks
│   ├── app_text_field.dart        # labelled outlined text field
│   ├── avatar_button.dart         # app-bar avatar (initials or icon)
│   ├── empty_state.dart           # empty-list placeholder
│   ├── lifecycle_badge.dart / status_badge.dart  # lifecycle and lost/found pills
│   ├── report_grid_card.dart      # feed grid tile
│   ├── report_image.dart          # single place that renders asset:/http(s)/file image paths, or a placeholder
│   └── segmented_pill.dart        # Lost/Found and All/Lost/Found segmented toggle
└── theme/
    └── app_colors.dart            # design palette
```

`database_helper.dart` is the project's original local-SQLite data layer
(schema, migrations, demo-data seeder). The app has since moved fully to
Supabase and nothing in `lib/` imports this file anymore — every line in it
is commented out so it compiles as dead code. It's kept in the repo
intentionally as a reference/backup (see the project report), not because
it's wired into the running app.

## Backend (Supabase)

The Supabase project URL and anon key are hardcoded in `lib/main.dart`
(`Supabase.initialize(...)`) — the anon key is safe to ship client-side by
Supabase's design, but note that **Row Level Security is currently disabled
on every table**, so all access control (ownership checks, admin-only
deletes) is enforced client-side in the service layer, not by the database.

Storage bucket: `lost_items` (public URLs are stored on `reports.imagePath`
and `report_images.path`; `asset:` prefixed paths refer to bundled sample
images instead of Storage).

Tables actually read/written by the app today:

| Table | Used by |
|---|---|
| `users` | `AuthService`, `AuthProvider` |
| `reports` | `ReportSupabaseService`, `ReportProvider` |
| `claim_questions` | `ReportSupabaseService` (owner-authored MCQ) |
| `report_images` | `ReportImageService` (extra gallery photos beyond the cover) |
| `claims` | `ReportSupabaseService` (claim quiz attempts) |
| `abuse_reports` | `AnalyticsService` (read-only open-flag count on the admin dashboard) |

`messages`, `notifications` and `favourites` exist in `schema.txt` but have
no corresponding code anywhere in `lib/` yet — they're reserved for
features that haven't been built. There is likewise no UI yet to *submit*
an abuse report; `admin_shell.dart` notes that flow as a future addition.

## Routing

Every route is registered in `AppRouter.generate` (`lib/main.dart`) rather
than scattered across screens:

| Route | Screen | Arguments |
|---|---|---|
| `/login` | `LoginScreen` | — |
| `/register` | `RegisterScreen` | — |
| `/main` | `MainShell` (student bottom nav) | — |
| `/admin` | `AdminShell` (admin bottom nav) | — |
| `/home` | `HomeFeedScreen` | — |
| `/item-detail` | `ItemDetailScreen` | `ItemReport` |
| `/report` | `ReportFormScreen` (create mode) | — |
| `/edit-report` | `ReportFormScreen` (edit mode) | `ItemReport` |
| `/my-reports` | `MyReportsScreen` | — |
| `/profile` | `ProfileScreen` | — |
| `/claim-quiz` | `ClaimQuizScreen` | `ItemReport` |
| `/gallery` | `ImageGalleryScreen` | `GalleryArgs` |

`main()` restores the session (if any) before the first frame and picks the
initial route: `/login` when logged out, `/admin` for an admin session,
`/main` otherwise.

## Getting started

```bash
flutter pub get
flutter run          # Android, iOS or Chrome — pick a connected device/emulator
```

The app targets Android and iOS as primary platforms, with a Chrome/web
build supported for demos (wrapped in a phone-sized frame in release web
builds; `device_preview`'s device frame + selector is shown automatically
in debug builds on any platform).

No `.env` or local config is needed to run it — the Supabase URL/anon key
ship in source (see [Backend](#backend--supabase) above).

## Tests

```bash
flutter test          # model, service and widget tests
flutter analyze       # flutter_lints ruleset, zero warnings/errors expected
```

| File | Covers |
|---|---|
| `test/models/app_user_test.dart` | `AppUser` mapping |
| `test/models/item_report_test.dart` | `ItemReport` mapping, `copyWith`, feed keyword/category filtering, `ClaimQuestion` option packing |
| `test/services/auth_service_test.dart` | `AuthService.login` / `getUserById` against a faked Supabase HTTP layer |
| `test/services/report_supabase_service_test.dart` | `ReportSupabaseService` CRUD and claim-question query building |
| `test/services/report_image_service_test.dart` | `ReportImageService.replaceAll` caps extra photos at 4 (5 with the cover) |
| `test/services/seed_and_role_test.dart` | **Not runnable** — leftover SQLite-era seeder test, entirely commented out alongside `database_helper.dart` |
| `test/widgets/app_smoke_test.dart` | App boots to the login screen when logged out; register route is reachable |
| `test/widgets/login_screen_test.dart` | Empty-form submission is blocked (FR-10) |

Two known, pre-existing test results are not bugs to chase:
- `seed_and_role_test.dart` fails to *load* (no `main()`) because the whole
  file is commented out along with the SQLite backup code it tested.
- `item_report_test.dart`'s "SQLite-compatible types" case expects
  `isResolved` to serialize as `0`/`1`; `ItemReport.toMap()` now writes a
  real `bool`, which is correct for Postgres/Supabase. The test asserts the
  old SQLite convention and hasn't been updated for the migration.

## Group

| Member | Main role | Supporting role |
|--------|-----------|-----------------|
| *[Member 1]* | Project Manager / Scrum Master | Documentation |
| *[Member 2]* | UI/UX Designer | Flutter Frontend Developer |
| *[Member 3]* | Flutter Frontend Developer | Presentation / Demo Lead |
| *[Member 4]* | Backend / Database Developer | State Management / Architecture |
| *[Member 5]* | Tester / QA Lead | Documentation Lead |
