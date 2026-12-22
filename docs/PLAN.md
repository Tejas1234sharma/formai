FormAI — Project Plan
AI personal trainer with real-time, on-device pose estimation. The user exercises in front of the phone camera; FormAI tracks body joints live, counts reps, gives real-time form feedback, and guides with voice cues.
Scope discipline
MVP first, then V2, then V3. Never build everything at once.
MVP exercises only: squat, push-up, plank. Three exercises with correct detection beat ten half-built ones.
One feature per step. Phone-test it, run flutter analyze with zero issues, then commit with a clear message before moving on.
Camera frames are never uploaded. Pose detection is fully on-device; only reps, scores, and workout summaries sync.
MVP (Weeks 1–4)
Auth + onboarding: Supabase email/Google login; profile (age, height, weight, goal, fitness level); camera permission flow with a clear explanation screen first.
Live pose tracking: camera preview + skeleton overlay (33 joints), squat/push-up detection, plank timer, automatic rep counting.
Form feedback: real-time cues (e.g. "Thoda aur neeche jao", "Back seedhi rakho"), voice coaching via text-to-speech, set-complete summary.
History + progress: workout history list, weekly reps/volume charts, personal bests.
V2 (Weeks 5–6)
AI workout plans via LLM API (goal + level based weekly plan, post-session form summary). API key never in the app — call through a Supabase Edge Function.
Health sync: Health Connect (Android), Apple Health (iOS).
Offline-first sync: workout saves locally with no network, syncs to Supabase when connectivity returns.
Streaks + FCM push reminders.
V3 (Week 7–8+, only if time)
RevenueCat subscription paywall, English + Hindi localization, social challenges/leaderboards, more exercises (lunges, bicep curls, jumping jacks, yoga poses).
Tech stack
Technology
Used for
Flutter + Dart
Whole app, Android + iOS from one codebase
Riverpod
State management + dependency injection
go_router
Navigation, deep links, auth guard
Freezed
Immutable models, sealed states
Clean Architecture
Presentation / Domain / Data layers, feature-first
MediaPipe Pose / ML Kit
33 body landmarks, on-device (pick whichever runs smoother on the test phone; compare FPS in Week 1)
Drift (SQLite)
Offline local database
Supabase
Auth, Postgres, Storage, Realtime, Row Level Security
flutter_tts
Voice coaching cues
fl_chart
Progress charts
FCM
Push reminders (V2)
Sentry
Crash reporting
GitHub Actions + Fastlane
CI/CD, automated builds
Architecture
Three layers, clear responsibilities:
Presentation — UI, Riverpod providers, screens (e.g. LiveWorkoutScreen, skeleton painter).
Domain — business logic, entities, use cases. Pure Dart, no Flutter imports (RepCounter, FormRulesEngine, angle maths). This keeps unit tests fast and reliable.
Data — camera, ML model, Drift, Supabase, APIs (PoseDetectorService, WorkoutRepository).
Data flow: Camera frames → Pose landmarks (33 joints) → Smoothing → Joint angles → Rep state machine → Form rules → UI + voice feedback → Save locally → Sync to Supabase.
Key rules:
Raw landmarks jitter. Apply exponential smoothing (or Kalman filter) before angle calculation, or rep counts will be wrong.
Joint angle = vector maths on three joints (e.g. hip–knee–ankle for knee angle). Pure Dart functions, unit-tested.
Do not process every frame. Frame-skip to 15–20 FPS detection so the UI stays at 60 FPS.
Ignore low-confidence joints; guide the user on camera distance/position.
Rep counting — state machines
Each exercise is a small state machine. Squat example:
STANDING (knee angle > 160°) → GOING DOWN → BOTTOM (angle < 100°) → GOING UP → STANDING = 1 rep
A rep counts only when the full cycle completes. Half squat = no rep + feedback "Thoda aur neeche jao".
Form rules (starting thresholds — tune on real workouts)
Exercise
Check
Threshold
Feedback
Squat
Knee angle at bottom
< 100° = full depth
"Depth kam hai, aur neeche jao"
Squat
Torso lean (shoulder–hip line)
45° lean
"Chest upar rakho"
Push-up
Elbow angle at bottom
< 90° = full rep
"Chest floor ke paas lao"
Push-up
Hip sag (shoulder–hip–ankle line)
15° deviation
"Hips upar rakho, body seedhi"
Plank
Hip alignment + hold time
deviation < 10°
"Hips mat girao" + timer pause
Folder structure (feature-first Clean Architecture)
lib/
  main.dart
  app.dart                  (MaterialApp + router)
  core/
    constants/  errors/  utils/  theme/
    services/               (tts, notifications, sentry)
  shared/
    widgets/  models/
  features/
    auth/         presentation/ domain/ data/
    onboarding/   presentation/ domain/ data/
    pose/         presentation/ (skeleton painter, camera view)
                  domain/       (landmark entity, angle maths, rep state machines, form rules)
                  data/         (MediaPipe / ML Kit service)
    workout/      presentation/ (picker, live session, summary) domain/ data/
    history/      presentation/ (list, charts) domain/ data/
    profile/      presentation/ domain/ data/
    ai_coach/     (V2: LLM plans)
    paywall/      (V3: RevenueCat)
test/
  domain/  widget/  golden/
integration_test/
Golden rule: no Flutter import in the domain layer.
Screens
Splash (session check + redirect), Onboarding, Login/Signup, Home (today's plan, streak, quick start), Exercise Picker, Live Workout (camera + skeleton, rep count, cues, timer), Summary, History, Progress Charts, Profile/Settings, Paywall (V3).
Database (Drift local + Supabase Postgres, same shape)
Table
Key fields
profiles
id, name, age, height_cm, weight_kg, goal, level, updated_at
exercises
id, name, muscle_group, difficulty, instructions
workout_sessions
id, user_id, started_at, ended_at, total_reps, form_score, synced
sets
id, session_id, exercise_id, reps, duration_sec, avg_form_score
form_events
id, set_id, event_type, message, occurred_at
plans (V2)
id, user_id, week_start, plan_json, generated_by
sync_queue (local only)
id, table_name, record_id, operation, created_at
Offline sync: local-first (always save to Drift first), sync queue uploads when online, last-write-wins on updated_at, Supabase Row Level Security on so each user sees only their own data.
Build order
Done (built, phone-tested, pushed — do not rebuild):
✅ Scaffold: folder structure, Riverpod, go_router, Freezed, MVP dependencies.
✅ Camera preview screen: permission handling, front/back switch, clean preview UI.
✅ Pose detection + skeleton overlay (ML Kit, 33 landmarks). Debug FPS ~14 on the test phone; profile-mode check pending.
✅ Joint angle calculation (knee, hip, elbow, shoulder) + unit tests.
✅ Squat, push-up, and plank trackers (rep state machines, form feedback, side-view testing).
✅ Voice coaching (flutter_tts behind a VoiceCoach abstraction).
✅ Offline workout history (Drift/SQLite, weekly chart, delete session). 98/98 tests at that point.
Next, in this order (one feature per step):
Exercise library / tutorial: Workout tab cards for Squat, Push-up, Plank; detail screens with steps, common mistakes, form tips matching what the camera checks; "Start with Camera" opens /pose pre-selected. No copyrighted images/videos.
Schedule: weekly workout schedule (which exercise on which day), stored locally in Drift.
Calories: MET-based calorie estimate per session using profile weight; show in history/summary.
Profile: name, age, height, weight, goal, level — stored locally first, Supabase sync later.
Auth + onboarding + Supabase sync (only after the above; core app must work fully offline first).
Testing
Unit: angle calculation (straight leg = 180°, right angle = 90°), rep state machine (half squat does not count), form rules, smoothing filter.
Widget: home, picker, summary screens.
Integration: login → workout save flow with fake pose data. Camera/ML are always faked in tests.
Rules for anyone (human or AI agent) working in this repo
Read this file before starting a task. Build only the one feature asked for.
State your plan first, then write code.
After changes: run flutter analyze, fix all issues, run relevant tests, explain what you created.
Never hardcode API keys. Secrets go in .env, and .env is never committed.
Android NDK on the dev machine is 30.0.16248370; android/app/build.gradle.kts pins ndkVersion = "30.0.16248370". Do not revert it to flutter.ndkVersion.
iOS builds need a Mac/Xcode later; keep code platform-neutral so nothing needs changing for iOS.