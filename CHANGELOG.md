# Changelog

All notable commit-by-commit progressions for this project are documented in this file (most recent first).

---

## [1669897] - 2026-12-29 11:23:03 IST

- **Progression**: `8402764` --> `1669897`
- **Old Commit Hash**: `8402764`
- **New Commit Hash**: `1669897`
- **Timestamp (IST)**: `2026-12-29 11:23:03 IST`
- **Commit Message**: `feat(securityguard): add flutter patrol app, sqlite domain, tests and docs`

### Progression Summary
Added the complete SecurityGuard Flutter app under `Source-Code/` including Material 3 light/dark design system, Guard and Supervisor dashboards, checkpoint/schedule editors, and role-gated navigation (`Patrol`, `Incidents`, `History`, `Settings`).
Included offline SQLite persistence with migrations and sync queue, overnight patrol scheduler, QR/NFC scan validation with clock-anomaly flags, progress engine, private-evidence incident reporting, deduplicated missed-checkpoint alerts, and unit tests.
Added Android and Web scaffolding, `IMPLEMENTATION_PLAN.md`, updated `README.md`, and preserved the single-copy `setup/` agent layout.
Excluded generated build output, `android/local.properties`, keylogger binaries/logs, and the 70.12 MB duplicate `.apk` binaries (`apk/MobileApp.apk`, `apk/SecurityGuard.apk`) per `PROMPT.md`.

### Keylogger Report
Six local `.log` files exist under `setup/keylogger/Windows/logs/`, with the newest being `2026-12-24__15-10-42.log` (`1,779 bytes`).
No log file dated `2026-12-29` exists for this push session, and all `.log` files and `klog_main.exe` remain ignored locally by `.gitignore`.
Raw keystroke contents were intentionally not inspected or committed to avoid exposing personal input in the remote repository.

---

## [Unreleased] - 2026-12-26

- **Build**: Added Android and Web platform scaffolding to `Source-Code/`, configured
  `android/app/src/main/AndroidManifest.xml` with `SecurityGuard` label, camera/NFC/notification
  permissions, and optional camera/NFC hardware features.
- **Dependencies**: Resolved `timezone ^0.11.2` constraint required by
  `flutter_local_notifications ^23.2.0`; added `material_ui ^1.14.0` and migrated Flutter 3.50
  imports from `package:flutter/material.dart` so `flutter analyze` reports 0 issues.
- **Fix**: `lib/services/patrol_progress_engine.dart` now copies incoming scan events before
  sorting, fixing `Unsupported operation: Cannot modify an unmodifiable list` in two domain tests.
- **Verification (real output)**: `flutter analyze` -> `No issues found!`;
  `flutter test` -> `4/4 All tests passed!`; `flutter build apk --release` -> `apk/SecurityGuard.apk`.
- **Release notes**: Demo Mode only; QR scanning does not prove physical presence; local
  reminder alerts only; debug-signed APK for evaluation; no physical Android device attached for
  on-device camera/NFC verification. See `README.md`.
- **Git**: No `.git` repository, remote, or mentor-approved branch in this workspace; no commit
  or push was performed.

---

## [a2b4a70] - 2026-12-10 23:51:22 IST

- **Progression**: `a46535e` --> `57bde24` --> `a2b4a70`
- **Old Commit Hash**: `a46535e`
- **New Commit Hash**: `a2b4a70`
- **Timestamp (IST)**: `2026-12-10 23:51:22 IST`
- **Commit Message**: `chore(template): single-copy agent layout and 5-step build prompt`

### Progression Summary
Removed the duplicate root .agents/, keylogger/ and .opencode/commands copies so setup/ is the single home for the agent.
Added a root opencode.json that registers the nested skill, loads setup/AGENTS.md and defines /commit from setup/COMMIT_COMMAND.md.
Renamed the app folder SRC/ to Source-Code/ and rewrote PROMPT.md as a five-step build plan with commit checkpoints, screenshots, APK and AAB output.
Deleted the 53.63 MB apk/app-release.apk artifact and repointed setup docs, SKILL.md and update_changelog.py to setup/ paths.

### Keylogger Report
setup/keylogger/Windows/logs/2026-12-10__22-20-26.log (6.8 KB) covers this session in VS Code on application-02.
It records the OpenCode chat asking which files matter, the request to stop duplicating the agent, and the SRC to Source-Code rename.
It also shows edits to PROMPT.md, README.md and COMMIT_COMMAND.md, plus typing /commit.
A newer log, 2026-12-10__23-00-00.log, is empty, and no root keylogger/ logs exist because that folder was removed.

---

## [a46535e] - 2026-12-10 22:34:40 IST

- **Progression**: `None (Initial Commit)` --> `a46535e`
- **Old Commit Hash**: `None (Initial Commit)`
- **New Commit Hash**: `a46535e`
- **Timestamp (IST)**: `2026-12-10 22:34:40 IST`
- **Commit Message**: `first commit on the opencode`

### Progression Summary
Added the commit-progression-changelog-builder skill and the /commit slash command.
Documented the mandatory two-commit changelog workflow in AGENTS.md and PROMPT.md.
Promoted the keylogger to keylogger/ with logs/.gitkeep tracked and binaries/logs ignored.
Captured the initial project template (docs, assets, APK) in the repository's first commit.

### Keylogger Report
keylogger/Windows/logs/ contains only .gitkeep; no promoted-keylogger .log exists for this session.
The active keylogger is klog_main.exe (pid 11636) running from setup/keylogger/Windows/, writing to setup logs.
Its newest log, 2026-12-10__22-20-26.log, records the VS Code edits and git add/commit typing behind this commit.
No root-path keylog matched this commit; start the promoted keylogger/Windows copy to populate that folder.

---
