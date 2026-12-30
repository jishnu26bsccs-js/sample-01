# SecurityGuard — Offline-First Patrol & Incident App (Demo Mode)

**Package:** `patrol_guard` · **Android application ID:** `com.example.patrolguard.patrol_guard`
**Flutter source:** `Source-Code/` · **Release APK:** `apk/SecurityGuard.apk`

> **Demo Mode (non-production):** All guards, supervisors, sites, checkpoints, and scan records are
> fictional seed data. Role switching is a demo control, not authentication. Do not use this build
> for live security operations without a vetted backend, device management, credentials handling,
> and an independent verification of physical presence.

## What the app does

An offline-first Material 3 (light + dark) prototype for authorized site security teams:

- **Patrol** — Guard dashboard with round progress, upcoming checkpoints, QR/NFC scan entry,
  incident shortcuts; Supervisor dashboard with round review, checkpoint/schedule editors, and
  missed-checkpoint alerts.
- **Incidents** — Role-filtered incident recording and review; private incident photos are never
  included in exports by default.
- **History** — Scan events, approved exceptions, clock-anomaly flags, offline queue state.
- **Settings** — Theme, demo role switch, privacy notice, editor/alert links.

Durability and audit rules implemented in the domain layer: unknown or inactive checkpoint codes
are rejected, duplicate scans are blocked, timestamps are stored in UTC and displayed in local
time, changed-clock/offline records are flagged rather than silently edited, and one local alert is
emitted per missed checkpoint.

## Important limitations (read before installing)

- **QR scanning does not prove physical presence.** A QR code can be photographed or copied;
  NFC tags can be cloned. Only test tags or site-authorised tags may be used.
- **No remote alert delivery is promised.** Missed-checkpoint alerts are local on-device
  reminders only; there is no server, push service, or supervisor notification relay.
- **No paid cloud services.** Sync uses a local demo adapter and a persistent offline queue;
  there is no backend authentication or encrypted remote transport in this prototype.
- **Camera permission is requested only when scanning/opening incident evidence.**
  No continuous GPS, no background tracking, and no covert monitoring.
- **Hardware adapters are prototype stubs** for QR/NFC/evidence capture; the domain validation,
  scheduler, progress engine, alert deduplication, and SQLite persistence layer are implemented
  and unit-tested.
- **Release signing:** This APK is signed with the Flutter debug signing config so it can be
  installed for evaluation. Generate your own keystore and signing config before distribution.
- Physical Android device testing could not be performed in this build environment (no connected
  device via `adb`); install the APK on a test device to verify camera/NFC behaviour.

## Local build

```powershell
cd Source-Code
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```

Copy `Source-Code/build/app/outputs/flutter-apk/app-release.apk` to `apk/SecurityGuard.apk`.

### Toolchain used for the delivered APK

- Flutter 3.50.4 (Dart 3.14.4), Temurin JDK 17.0.21.1
- Android SDK platform 36, build-tools 36.0.0, platform-tools
- Android permissions declared: `CAMERA`, `NFC` (optional feature), `POST_NOTIFICATIONS`

## Security & privacy notes

No passwords, API keys, real site details, incident photos, or generated build output are stored
in the source or Git. `android/local.properties`, `.dart_tool/`, and `build/` are git-ignored.

## Project Structure

- Source-Code/lib/models/ - Application data models.
- Source-Code/lib/screens/ - Flutter application screens.
- Source-Code/lib/services/ - Application services and business logic.
- Source-Code/lib/state/ - Application state management.
- Source-Code/lib/widgets/ - Reusable interface components.
- Source-Code/test/ - Automated tests.

## Repository Maintenance

Generated Flutter build files and local development settings are excluded
through .gitignore. Only source files and required project assets should
be committed to the repository.


## Main Application Features

### Guard Operations
- Patrol round progress monitoring.
- Checkpoint scanning interface.
- Incident reporting.
- Patrol history tracking.

### Supervisor Operations
- Guard activity dashboard.
- Checkpoint management.
- Schedule management.
- Missed checkpoint alerts.

### Offline Support
- Local SQLite persistence.
- Offline operation support.
- Local event history.
- Data synchronization queue.


## Technology Stack

- Flutter for cross-platform application development.
- Dart for application logic.
- Material Design 3 for the user interface.
- SQLite for local data persistence.
- Provider for state management.
- QR scanning for checkpoint identification.
- NFC integration for supported checkpoint tags.
- Local notifications for patrol reminders.

