# IRONPULSE ⚡

Neon gym progress tracker for Android (Flutter). Offline-first: all data stays on the device.

**Get the APK:** see [Releases](../../releases) (built automatically by GitHub Actions on every push to `main`).

## Features
- Workout logging: routines or empty workouts, weight/reps/RPE, previous numbers, warm-up / drop / failure sets, supersets, notes, rest timer (ring + vibration + sound), plate calculator
- Progress: e1RM charts, PR board, weekly volume, muscle radar, muscle heatmap (3D-tilt body map), GitHub-style calendar
- Smart coaching: progressive overload suggestions, plateau detection, deload advice, plan generator (Full Body / Upper-Lower / PPL)
- Body: measurements with charts, progress photos with before/after slider + timeline
- Gamification: XP, levels, ranks (Rookie → Legend) with badge art, streak flame, achievements, monthly challenges, PR confetti + flash + haptics
- Social (simulated offline): feed with emoji reactions, leaderboards, friends, shareable 9:16 story cards
- 231 exercises with animated demos and target-muscle maps; custom exercises
- Home screen widget (streak, next workout, weekly ring), kg/lb, CSV export

## Not yet real (stubbed)
- Social backend (friends/feed are generated on-device)
- Health Connect / Google Fit sync and Wear OS app (settings toggles only)

## Dev
```
flutter pub get && flutter test && flutter build apk --release
```
Optional release signing: add repo secrets `KEYSTORE_B64` (base64 .jks, alias `ironpulse`) and `KEY_PASSWORD`.
