# Implementation Plan — Security Guard Patrol & Incident App

> **Template root:** `Common-Template-main/Common-Template-main/`
> **Working folder:** `Source-Code/` (all `flutter` commands run here)
> **Status:** Draft awaiting approval (no app code written yet; `Source-Code/` untouched)
> **Proposed App Name / Package ID:** `PatrolGuard` / `com.example.patrol_guard` *(placeholder — confirm before Step 3)*

---

## 1. Goal & Scope

- **Statement:** An offline-first Flutter mobile application (Android primary, Chrome Web preview) for authorized site security teams. Supervisors assign patrol rounds, Guards scan checkpoints (QR/NFC/manual fallback), record incidents with optional photo evidence, and submit completed rounds; Supervisors then review missed checkpoints, incidents, and alerts.
- **Outcome:** Opening the app shows a working Material 3 (light & dark) prototype backed by local SQLite persistence with separated `models/`, `services/`, `widgets/`, and `screens/` layers, passing `flutter analyze` and `flutter test`, using zero paid cloud services.
- **Authorized use & demo access note:** For authorized facility security operations only. If the initial prototype uses a local Guard/Supervisor role switcher instead of backend authentication, it is explicitly labeled **Demo Mode (non-production)**. No covert tracking, background surveillance, or bundling of `setup/keylogger/` in the mobile app.

---

## 2. Environment & Toolchain Status (Audited)

| Component | Status | Notes / Action Required |
|---|---|---|
| **Git** | `PASS` | `git version 2.56.1.windows.2` installed; global user configured; **no `.git` repo initialized** in this folder yet |
| **OpenCode** | `PASS` | `opencode.ps1` / `opencode.cmd` found under `%APPDATA%\npm` (PowerShell script execution policy blocks `.ps1`; use `opencode.cmd` or adjust scope as needed) |
| **Antigravity** | `PASS` | Active AI agent environment |
| **Flutter / Dart SDK** | `MISSING` | Install Flutter stable (includes Dart) and add `flutter\bin` to `PATH` |
| **JDK (Java 17 recommended)** | `MISSING` | Install Eclipse Temurin JDK 17 (LTS); set `JAVA_HOME` (minimum Java 11 required by `flutter_local_notifications` desugaring) |
| **Android SDK & `adb`** | `MISSING` | Install Android Studio or Command-Line Tools (`sdkmanager`), platform-tools, build-tools, and API 35+; set `ANDROID_HOME` and accept licenses |
| **Gradle** | `MISSING` | Global install optional — Flutter generates `Source-Code/android/gradlew` per project once JDK + Android SDK are present |
| **Python 3** | `MISSING` (alias) | Only Windows Store alias exists (`...\WindowsApps\python.exe`, inaccessible in sandbox); optional for `update_changelog.py` helper |

### Suggested Windows Install Commands (run manually outside sandbox)

```powershell
# Core toolchain via winget (verify installed paths after running)
winget install --id EclipseAdoptium.Temurin.17.JDK -e
winget install --id Google.AndroidStudio -e
winget install --id Python.Python.3.12 -e

# Flutter SDK: download stable zip from https://docs.flutter.dev/get-started/install/windows/mobile
# Extract to C:\src\flutter and add C:\src\flutter\bin to User PATH.

# Verify everything after opening a new terminal:
java -version
flutter doctor -v
git --version
adb devices
```

> **Android build note:** Do **not** commit `Source-Code/android/local.properties` (already ignored by `.gitignore`).

---

## 3. Compatible Free / Open-Source Dependencies (No Paid Services)

All selected dependencies are free/open-source and require no Firebase, paid push services, or cloud API keys for the initial prototype.

| Purpose | Package | Version (pub.dev) | Android / Web Compatibility Notes |
|---|---|---|---|
| **QR / Barcode Scanning** | `mobile_scanner` | `^7.5.1` | CameraX on Android (**requires `minSdkVersion 23+`**); Chrome Web supported (falls back to manual entry if no webcam) |
| **NFC Scanning** | `nfc_manager` + `nfc_manager_ndef` | `^4.4.0` + `^1.0.1` | Android NFC (`android.permission.NFC` + optional `android.hardware.nfc` `required="false"`); **not supported on Web** — guarded by `kIsWeb` capability check |
| **Local Database (Offline-First)** | `sqflite` + `sqflite_common_ffi_web` | `^2.4.7` + `^1.3.2` | Native SQLite on Android; IndexedDB/WASM SQLite on Web (`dart run sqflite_common_ffi_web:setup` places `sqlite3.wasm` & `sqflite_sw.js` in `web/`). Add `path` via `flutter pub add path` |
| **Local File Paths** | `path_provider` | `^2.1.6` | Stores incident photo references locally on Android; guarded for Web |
| **Camera / Photo Evidence** | `image_picker` | `^1.2.4` | Free system camera & gallery capture on Android and Web file picker |
| **Local Notifications** | `flutter_local_notifications` + `timezone` + `flutter_timezone` | `^23.2.0` + `^0.10.0` + `^5.0.0` | On-device overdue/missed-checkpoint & patrol-assignment alerts (no paid FCM). Android requires **core library desugaring** (`com.android.tools:desugar_jdk_libs:2.1.4`) and `POST_NOTIFICATIONS` runtime permission on Android 13+ |
| **Stable IDs** | `uuid` | `^4.7.0` | Generates immutable UUID v4 primary keys offline |
| **State Management** | `provider` | `^6.1.6` | Lightweight `ChangeNotifier` wiring between `services/` and `screens/` |

> **Alternative considered:** `drift` (`^2.36.0`) + `drift_flutter` (`^0.3.0`) offers compile-time typed SQL queries if the schema grows complex later. `sqflite` + `sqflite_common_ffi_web` is chosen for the prototype to avoid `build_runner` codegen overhead while still working offline on both Android and Web.

### Required Android Manifest & Gradle Configuration (Applied in Step 3 / M2–M4)

- `android/app/build.gradle(.kts)`:
  - `minSdk = 23` (required by `mobile_scanner`)
  - `compileOptions`: Java 11+, `isCoreLibraryDesugaringEnabled = true`
  - `dependencies`: `coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")`
- `android/app/src/main/AndroidManifest.xml`:
  - `<uses-permission android:name="android.permission.CAMERA" />`
  - `<uses-permission android:name="android.permission.NFC" />`
  - `<uses-feature android:name="android.hardware.nfc" android:required="false" />`
  - `<uses-permission android:name="android.permission.POST_NOTIFICATIONS" />`

---

## 4. Entity Schema & Stable ID Strategy

### Stable ID Rules (Offline-First & Sync-Ready)

1. **Primary key (`id`):** Immutable **UUID v4** (`Uuid().v4()`), generated at record creation. Never derived from mutable names/titles and never auto-incrementing integers (avoids ID collisions across offline devices).
2. **Human-readable code (`code`):** Immutable business identifier separate from `id` (e.g., `GRD-001`, `SITE-NORTH`, `CP-N-01`, `INC-20261224-001`, `ALT-20261224-001`).
3. **Timestamps:** Stored as **ISO-8601 UTC strings** (`createdAt`, `updatedAt`, `occurredAt`, `submittedAt`, `reviewedAt`).
4. **Integrity:** Master entities (`Guard`, `Site`, `Checkpoint`) use `isActive` soft-disable instead of hard delete so historical logs never lose foreign keys. Event entities (`ScanEvent`, submitted `Incident`) are **append-only / immutable** for Guard users.

### Core Entities

#### `Guard` (`guards` table)
| Field | Type | Key / Rule |
|---|---|---|
| `id` | `TEXT` | **PK**, UUID v4 (stable) |
| `code` | `TEXT` | `UNIQUE`, immutable badge/employee code (e.g., `GRD-001`) |
| `fullName` | `TEXT` | Required |
| `role` | `TEXT` | Enum: `guard` \| `supervisor` |
| `phone` | `TEXT?` | Optional operational contact |
| `assignedSiteId` | `TEXT?` | **FK → `sites.id`** |
| `isActive` | `INTEGER` | `1`/`0` soft-status |
| `createdAt` | `TEXT` | ISO-8601 UTC |
| `updatedAt` | `TEXT` | ISO-8601 UTC |

#### `Site` (`sites` table)
| Field | Type | Key / Rule |
|---|---|---|
| `id` | `TEXT` | **PK**, UUID v4 (stable) |
| `code` | `TEXT` | `UNIQUE`, immutable site code (e.g., `SITE-NORTH`) |
| `name` | `TEXT` | Required |
| `address` | `TEXT?` | Optional physical description |
| `timezone` | `TEXT` | IANA timezone (e.g., `Asia/Kolkata`) |
| `isActive` | `INTEGER` | `1`/`0` soft-status |
| `createdAt` | `TEXT` | ISO-8601 UTC |
| `updatedAt` | `TEXT` | ISO-8601 UTC |

#### `Checkpoint` (`checkpoints` table)
| Field | Type | Key / Rule |
|---|---|---|
| `id` | `TEXT` | **PK**, UUID v4 (stable) |
| `code` | `TEXT` | `UNIQUE`, immutable tag code (e.g., `CP-N-01`) |
| `siteId` | `TEXT` | **FK → `sites.id`**, indexed |
| `name` | `TEXT` | Required (e.g., `Main Gate`, `East Stairwell`) |
| `locationHint` | `TEXT?` | Optional zone/floor guidance |
| `sequenceOrder` | `INTEGER` | Expected patrol order within site route |
| `qrPayload` | `TEXT?` | Expected QR/barcode string (unique per active checkpoint) |
| `nfcTagUid` | `TEXT?` | Expected NFC UID/NDEF payload (unique per active checkpoint) |
| `isMandatory` | `INTEGER` | `1`/`0` whether missing flags review |
| `isActive` | `INTEGER` | `1`/`0` soft-status |
| `createdAt` | `TEXT` | ISO-8601 UTC |
| `updatedAt` | `TEXT` | ISO-8601 UTC |

#### `PatrolRound` (`patrol_rounds` table — links Supervisor assignment → Guard execution → Supervisor review)
| Field | Type | Key / Rule |
|---|---|---|
| `id` | `TEXT` | **PK**, UUID v4 (stable) |
| `code` | `TEXT` | `UNIQUE`, e.g., `RND-20261224-001` |
| `siteId` | `TEXT` | **FK → `sites.id`** |
| `assignedGuardId` | `TEXT` | **FK → `guards.id`** |
| `assignedByGuardId` | `TEXT` | **FK → `guards.id`** (supervisor) |
| `dueAt` | `TEXT` | ISO-8601 UTC deadline |
| `startedAt` | `TEXT?` | Set when Guard starts round |
| `submittedAt` | `TEXT?` | Set when Guard submits round (locks Guard edits) |
| `reviewedAt` | `TEXT?` | Set when Supervisor finishes review |
| `reviewedByGuardId` | `TEXT?` | **FK → `guards.id`** (supervisor) |
| `status` | `TEXT` | Enum: `assigned` \| `inProgress` \| `submitted` \| `submittedMissed` \| `reviewed` \| `closed` |
| `closingNote` | `TEXT?` | Guard handover note |
| `reviewSummary` | `TEXT?` | Supervisor review notes |
| `parentRoundId` | `TEXT?` | **FK → `patrol_rounds.id`** (links reassigned follow-up rounds) |
| `createdAt` | `TEXT` | ISO-8601 UTC |
| `updatedAt` | `TEXT` | ISO-8601 UTC |

#### `ScanEvent` (`scan_events` table — append-only)
| Field | Type | Key / Rule |
|---|---|---|
| `id` | `TEXT` | **PK**, UUID v4 (stable) |
| `roundId` | `TEXT` | **FK → `patrol_rounds.id`**, indexed |
| `siteId` | `TEXT` | **FK → `sites.id`** |
| `checkpointId` | `TEXT` | **FK → `checkpoints.id`**, indexed |
| `guardId` | `TEXT` | **FK → `guards.id`** |
| `method` | `TEXT` | Enum: `qr` \| `nfc` \| `manual` |
| `status` | `TEXT` | Enum: `scanned` \| `skipped` \| `invalidTag` |
| `rawTagValue` | `TEXT?` | Exact scanned QR/NFC payload for audit |
| `note` | `TEXT?` | Required if `status == skipped` or `method == manual` |
| `photoPath` | `TEXT?` | Optional local photo URI |
| `occurredAt` | `TEXT` | ISO-8601 UTC (immutable) |
| `createdAt` | `TEXT` | ISO-8601 UTC (immutable) |

#### `Incident` (`incidents` table)
| Field | Type | Key / Rule |
|---|---|---|
| `id` | `TEXT` | **PK**, UUID v4 (stable) |
| `code` | `TEXT` | `UNIQUE`, e.g., `INC-20261224-001` |
| `roundId` | `TEXT?` | **FK → `patrol_rounds.id`** (nullable for ad-hoc incident) |
| `siteId` | `TEXT` | **FK → `sites.id`**, indexed |
| `checkpointId` | `TEXT?` | **FK → `checkpoints.id`** |
| `reportedByGuardId` | `TEXT` | **FK → `guards.id`** |
| `category` | `TEXT` | Enum: `unlockedDoor` \| `hazard` \| `intrusion` \| `equipmentFault` \| `maintenance` \| `other` |
| `severity` | `TEXT` | Enum: `low` \| `medium` \| `high` \| `critical` |
| `description` | `TEXT` | Required non-empty description |
| `photoPathsJson` | `TEXT` | JSON array of local photo paths (`[]` default) |
| `status` | `TEXT` | Enum: `open` \| `acknowledged` \| `resolved` \| `closed` |
| `occurredAt` | `TEXT` | ISO-8601 UTC (immutable) |
| `createdAt` | `TEXT` | ISO-8601 UTC |
| `updatedAt` | `TEXT` | ISO-8601 UTC |

#### `Alert` (`alerts` table)
| Field | Type | Key / Rule |
|---|---|---|
| `id` | `TEXT` | **PK**, UUID v4 (stable) |
| `code` | `TEXT` | `UNIQUE`, e.g., `ALT-20261224-001` |
| `type` | `TEXT` | Enum: `missedCheckpoint` \| `overdueRound` \| `criticalIncident` \| `invalidScan` \| `assignment` |
| `severity` | `TEXT` | Enum: `info` \| `warning` \| `critical` |
| `siteId` | `TEXT` | **FK → `sites.id`**, indexed |
| `roundId` | `TEXT?` | **FK → `patrol_rounds.id`** |
| `checkpointId` | `TEXT?` | **FK → `checkpoints.id`** |
| `incidentId` | `TEXT?` | **FK → `incidents.id`** |
| `targetGuardId` | `TEXT?` | **FK → `guards.id`** (recipient guard/supervisor) |
| `message` | `TEXT` | Concise alert summary |
| `status` | `TEXT` | Enum: `unread` \| `acknowledged` \| `resolved` \| `dismissed` |
| `disposition` | `TEXT?` | Enum (review): `verified` \| `excused` \| `followUpRequired` \| `reassigned` |
| `acknowledgedByGuardId` | `TEXT?` | **FK → `guards.id`** |
| `acknowledgedAt` | `TEXT?` | ISO-8601 UTC |
| `reviewNote` | `TEXT?` | Supervisor comment on missed checkpoint / alert |
| `createdAt` | `TEXT` | ISO-8601 UTC |
| `updatedAt` | `TEXT` | ISO-8601 UTC |

---

## 5. Architecture & Folder Structure (`Source-Code/lib/`)

Strict separation of **models**, **services**, **widgets**, and **screens**:

```text
Source-Code/
  lib/
    main.dart                         # App entry, DB + notification init, Provider wiring
    app.dart                          # MaterialApp, Material 3 light/dark theme, bottom nav shell
    theme/
      app_theme.dart                  # ColorScheme (light + dark), typography, component themes
    models/                           # Pure immutable entities + enums + toMap/fromMap
      enums.dart
      guard.dart
      site.dart
      checkpoint.dart
      patrol_round.dart
      scan_event.dart
      incident.dart
      alert.dart
    services/                         # Persistence, business logic & hardware/platform adapters
      id_service.dart                 # UUID v4 & human-readable code generator
      database_service.dart           # SQLite init (Android + Web FFI), migrations, seed data
      patrol_repository.dart          # CRUD for Guard, Site, Checkpoint, PatrolRound
      scan_repository.dart            # Append-only ScanEvent writes + route validation
      incident_repository.dart        # Incident CRUD + local photo metadata
      alert_repository.dart           # Alert generation, acknowledgement & missed-checkpoint review
      qr_scanner_service.dart         # mobile_scanner wrapper + web/manual fallback
      nfc_service.dart                # nfc_manager wrapper + capability check
      camera_service.dart             # image_picker wrapper for evidence photos
      notification_service.dart       # flutter_local_notifications + timezone scheduling
    state/                            # Lightweight ChangeNotifier controllers
      session_controller.dart         # Active role/user switcher (Demo Mode)
      patrol_controller.dart          # Assigned rounds, active scan session, submission state
      incident_controller.dart        # Incident listing & creation
      alert_controller.dart           # Alerts, overdue checks & supervisor missed-checkpoint review
    widgets/                          # Reusable UI components (no direct DB access)
      role_badge.dart
      status_chip.dart
      checkpoint_tile.dart
      incident_card.dart
      alert_tile.dart
      summary_metric_card.dart
      empty_state_view.dart
      demo_mode_banner.dart
    screens/                          # Route-level UI pages
      dashboard_screen.dart           # Role-aware home overview + quick actions
      patrols_screen.dart             # Guard: assigned/history; Supervisor: assign/monitor rounds
      assign_patrol_screen.dart       # Supervisor creates & assigns patrol round
      active_patrol_screen.dart       # Guard starts round, views checkpoint checklist, submits
      scan_checkpoint_screen.dart     # QR / NFC / manual tag entry + validation feedback
      incidents_screen.dart           # Filterable incident log
      report_incident_screen.dart     # Form with category, severity, description, camera photo
      alerts_review_screen.dart       # Alerts list & Supervisor missed-checkpoint disposition review
      sites_checkpoints_screen.dart   # Master list of sites, checkpoints & guards (Supervisor)
      settings_screen.dart            # Theme toggle (light/dark/system), role switcher, demo reset
  test/
    models/                           # Serialization & stable ID tests
    services/                         # Patrol workflow, missed-checkpoint & alert rule unit tests
    widgets/                          # Key screen/widget smoke tests
```

### Bottom Navigation Items

| Tab | Screen | Guard View | Supervisor View |
|---|---|---|---|
| **Home** | `DashboardScreen` | Active patrol & today's status | Live rounds, missed & open alerts KPIs |
| **Patrols** | `PatrolsScreen` | Assigned rounds, start & submit | Assign new patrol, monitor rounds |
| **Incidents** | `IncidentsScreen` | Log & view own incidents | View & triage all site incidents |
| **Alerts** | `AlertsReviewScreen` | Personal assignment / overdue alerts | Missed-checkpoint & alert review queue |
| **More** | `SettingsScreen` | Theme, Demo Mode role switcher | Sites/Checkpoints/Guards, theme, role switcher |

---

## 6. Theme

- **Material 3** (`useMaterial3: true`) with both **Light** and **Dark** themes (`ThemeMode.system` default, user-selectable).
- Semantic status colors for security operations:
  - `Scanned / Reviewed / Verified`: teal/green
  - `In Progress / Info`: slate blue
  - `Warning / Missed / Excused`: amber
  - `Critical / Intrusion / Overdue`: muted red
- High-contrast touch targets (minimum `48dp`) suited for gloved/field use.

---

## 7. Milestones (M1–M6) & Screenshot Plan

Each milestone is a single, commit-ready increment producing 1 real Chrome screenshot (`assets/screenshots/NN-short-name.png`), verified by `flutter analyze` and `flutter test`, with **2 commits per checkpoint** (primary + `docs(changelog)`).

| Milestone | Delivers | Screenshot | Verification |
|---|---|---|---|
| **M1** — Foundation & Theme | `models/`, `id_service`, `database_service` (seed data), Material 3 light/dark `app_theme`, bottom nav shell, `Demo Mode` role switcher | `01-dashboard-theme.png` | `flutter analyze` + model serialization unit tests |
| **M2** — Master Data & Assignment | Sites/Checkpoints/Guards read/create screens, `patrol_repository`, Supervisor `AssignPatrolScreen` + local notification hook | `02-assign-patrol.png` | `flutter analyze` + assignment validation tests |
| **M3** — Guard Active Round & Scanning | `ActivePatrolScreen`, `ScanCheckpointScreen`, `qr_scanner_service`, `nfc_service` (with manual/web fallback), append-only `ScanEvent` persistence | `03-active-patrol-scan.png` | `flutter analyze` + scan/duplicate/invalid-tag tests |
| **M4** — Incidents & Camera Evidence | `IncidentsScreen`, `ReportIncidentScreen`, `camera_service` (`image_picker`), local photo metadata, severity-based `Alert` creation | `04-report-incident.png` | `flutter analyze` + incident validation tests |
| **M5** — Submit Round & Missed Alerts | Guard round submission summary (explicit unscanned warning, read-only lock), automatic `missedCheckpoint` `Alert` generation | `05-submit-round-summary.png` | `flutter analyze` + round submission & missed-count tests |
| **M6** — Supervisor Review & Polish | `AlertsReviewScreen` with per-checkpoint disposition (`Verified`/`Excused`/`Follow-up`/`Reassign`), follow-up round creation, dark-mode polish | `06-supervisor-review.png` | `flutter analyze` + full workflow unit & widget tests |

---

## 8. Risks & Open Questions

1. **Missing toolchain in current environment:** `flutter`, JDK, Android SDK/`adb`, and runnable `python` are not yet installed/on `PATH`. Step 3 cannot execute `flutter create` until Flutter is installed.
2. **Git repo not initialized:** Neither parent nor inner `Common-Template-main/` contains `.git`. Confirm repo root and `origin` URL before Step 3's first push.
3. **Web vs. Android hardware parity:** NFC (`nfc_manager`) does not run in Chrome; camera/QR permissions vary on desktop browsers. Services will isolate platform calls so Web preview stays functional via manual/simulated checkpoint input while Android uses real QR/NFC/camera hardware.
4. **`flutter_local_notifications` + `mobile_scanner` Gradle config:** Confirm Android Gradle Plugin / Kotlin DSL compatibility when Flutter scaffolds `Source-Code/android/` (specifically `minSdk = 23` and `desugar_jdk_libs:2.1.4`).
5. **Authentication scope:** Confirm whether `Demo Mode` local role switching is approved for the initial prototype or if a local PIN/login screen is required.
6. **App name & package ID:** Confirm final values for `<app_name>` and `--org` before running `flutter create`.
