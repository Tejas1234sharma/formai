# FormAI

**AI personal trainer with real-time, on-device pose estimation — built with Flutter.**

FormAI uses your phone camera to track body joints in real time, check exercise form, count reps, and give voice coaching — with all pose processing happening on the device, so camera frames never leave the phone.

> 🚧 **Status: actively in development.** Project scaffold, camera preview, and real-time pose detection with a skeleton overlay are done and tested on a real Android device; joint angles and the squat rep counter are next. See [`docs/PLAN.md`](docs/PLAN.md) for the full plan and build order.

## Planned MVP

- Camera permission flow with a privacy explanation before the OS prompt
- Real-time pose detection with a skeleton overlay (ML Kit)
- Squat, push-up, and plank tracking with joint-angle calculations
- Automatic rep counting with a state machine
- Form feedback (e.g. squat depth, push-up elbow angle, plank alignment)
- Voice cues with text-to-speech
- Workout history and progress charts

## Tech stack

- **Flutter / Dart** — cross-platform app (Android first, iOS-ready)
- **ML Kit Pose Detection** (`google_mlkit_pose_detection`) — on-device pose estimation
- **Riverpod** — state management
- **go_router** — navigation
- **Freezed + json_serializable** — immutable models and serialization
- **Dio** — networking
- **flutter_secure_storage / shared_preferences** — local storage

## Architecture

Feature-first Clean Architecture. Each feature (`auth`, `workout`, `pose`, `history`, `profile`) is split into `data`, `domain`, and `presentation` layers:

```
lib/
├── app/          # App widget, router, theme
├── core/         # Constants, errors, network, storage, shared widgets
└── features/
    └── {auth, workout, pose, history, profile}/
        ├── data/          # Datasources, models, repository implementations
        ├── domain/        # Entities, repository contracts, use cases
        └── presentation/  # Providers, screens, widgets
```

## Getting started

```bash
flutter pub get
dart run build_runner build   # generate Freezed / Riverpod files
flutter run                   # run on a connected device
```

Run checks before committing:

```bash
flutter analyze
flutter test
```

## Privacy

Pose detection runs fully on-device. Camera frames are processed locally and are never uploaded.

## Roadmap

1. ✅ Project scaffold — Clean Architecture, Riverpod, go_router, Freezed
2. ✅ Camera preview — permission flow, front/back switch, lifecycle handling
3. ✅ Real-time pose detection with skeleton overlay — ML Kit, 33 landmarks, FPS badge, throttled frame processing
4. ⏳ Joint angles + squat rep counter
5. ⏳ Form feedback and voice coaching
6. ⏳ Workout history and progress charts
7. ⏳ Backend sync (Supabase), health sync, and more exercises

---

Built by [Tejasvi Sharma](https://github.com/Tejas1234sharma).
