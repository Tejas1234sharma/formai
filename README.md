# FormAI

**An offline-first AI personal trainer built with Flutter that tracks exercise form in real time using on-device pose detection.**

FormAI uses your phone camera to detect body joints locally, count reps, give form feedback with voice coaching, track streaks and calories, and optionally sync workouts to Supabase. Camera frames are processed on your device and are never uploaded.

## Features

- **Real-time on-device pose detection:** Streams camera frames to Google ML Kit (`google_mlkit_pose_detection`) and renders a live skeleton overlay in portrait mode with adaptive frame throttling and a debug FPS badge.
- **Live rep counting & plank timer:** Pure Dart state machines for **Squat**, **Push-up**, and **Plank** with angle smoothing, hysteresis, debounce, and missing-landmark safety.
- **Push-up form check setup phase:** Live pre-set checklist (arms straight, hands under shoulders, back straight, body in frame) with a countdown before counting begins.
- **Voice coaching:** Offline text-to-speech (`flutter_tts`) with rep count announcements, deduplicated cooldown-gated form cues, plank 10-second milestones, and a mute toggle.
- **Exercise library:** Cards and detail screens for Squat, Push-up, and Plank with step-by-step guides, common mistakes, form tips aligned with camera checks, and "Start with Camera".
- **Weekly schedule & reminders:** Mon–Sun plan stored in Drift with target reps/hold time, today's workout card on the home screen, completion ticks matched by local date, and optional daily reminders (`flutter_local_notifications`).
- **Calorie estimation:** MET-based calorie calculation (`calories = MET × weightKg × durationHours`) using Squat (5.0), Push-up (3.8), and Plank (3.3), with a 70 kg default fallback marked as estimated when profile weight is unset.
- **Profile & BMI:** Local profile (name, age, height, weight, fitness goal) with validation and live BMI calculation + category indicator.
- **Workout history, streaks & progress:** Offline Drift/SQLite storage, day-grouped session list, total workouts/reps, weekly calories, current & best streak tracking, weekly (last 7 days) and monthly (last 4 weeks) bar charts (`fl_chart`), and personal bests.
- **Optional Supabase auth & cloud sync:** Email/password sign-up and sign-in with Row Level Security (`docs/supabase_setup.sql`), last-write-wins sync on `updatedAt`, and full offline fallback when unconfigured or logged out.

## Tech Stack

- **Flutter / Dart** (portrait-locked UI, Android first, iOS-ready codebase)
- **Riverpod** (`flutter_riverpod` + `riverpod_annotation`) — state management & DI
- **go_router** — tabbed shell navigation & routes
- **Drift (SQLite)** — offline-first local persistence with versioned migrations
- **Google ML Kit Pose Detection** — on-device 33-landmark pose estimation
- **flutter_tts** — on-device voice coaching
- **flutter_local_notifications** + **timezone** — local workout reminders
- **fl_chart** — weekly and monthly progress bar charts
- **supabase_flutter** — optional authentication and cloud backup/sync
- **Freezed + json_serializable** — code generation setup

## Architecture

Feature-first Clean Architecture: each feature is divided into `domain` (pure Dart entities, repositories, and use cases with no Flutter imports), `data` (Drift/ML Kit/Supabase implementations), and `presentation` (Riverpod providers, screens, and widgets).

```text
lib/
├── app/            # Root widget, go_router routes, Material theme
├── core/           # Shared constants, errors, network, storage, widgets
└── features/
    ├── auth/       # Optional Supabase auth, .env config, last-write-wins sync
    ├── history/    # Drift DB, session records, streaks, charts, personal bests
    ├── pose/       # Camera preview, ML Kit streaming, skeleton painter, angles
    ├── profile/    # Local user profile, validator, BMI & MET calorie calculators
    ├── schedule/   # Mon-Sun weekly plan, completion tracking, local reminders
    └── workout/    # Exercise library, trackers, form checker, voice coach
```

Database schema changes are handled through versioned Drift migrations in `lib/features/history/data/datasources/app_database.dart` (currently `schemaVersion = 4`).

## Screenshots

_Add device screenshots here (Workout home, Live Pose & Form Check, Schedule, History & Charts, Profile & BMI)._

## Getting Started

1. Install dependencies:
   ```bash
   flutter pub get
   ```

2. _(Optional, for Supabase sync)_ Copy `.env.example` to `.env` and fill in your project values (never commit `.env`):
   ```env
   SUPABASE_URL=https://YOUR_PROJECT.supabase.co
   SUPABASE_ANON_KEY=YOUR_PUBLISHABLE_OR_ANON_KEY
   ```
   Then run `docs/supabase_setup.sql` in the Supabase SQL Editor to create the tables and Row Level Security policies.

3. Run the app:
   ```bash
   flutter run --dart-define-from-file=.env
   ```
   Without `.env` values (or when running plain `flutter run`), FormAI skips Supabase initialization and works fully offline.

4. Run code generation after modifying Drift tables or `@riverpod` / `@freezed` definitions:
   ```bash
   dart run build_runner build
   ```

## Running Tests & Analysis

```bash
flutter analyze
flutter test
```

## Current Limitations

- **Pose detection speed:** Runs around **14 FPS** on mid-range Android devices (target cadence is ~18 FPS with adaptive frame dropping).
- **Camera angle:** Reliable tracking for squat, push-up, and plank requires a **side-view** position in portrait orientation with key joints (shoulder, elbow/wrist, hip, knee/ankle) clearly visible in frame.
- **Calorie estimates:** MET-based estimates are general approximations and do not account for individual metabolism, heart rate, or added weights.
- **iOS testing:** The Dart codebase is platform-neutral, but iOS builds and notification permissions still require verification on macOS/Xcode.
- **Scope:** MVP currently supports three exercises only (Squat, Push-up, and Plank).

---

Built by [Tejasvi Sharma](https://github.com/Tejas1234sharma).
