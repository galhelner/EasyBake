---
name: app-version-upgrade
description: >-
  Upgrades the EasyBake Flutter mobile app version and build number in pubspec.yaml.
  Use this skill whenever the user asks to upgrade, bump, increment, or update the app's version.
---

# App Version Upgrade

This skill standardizes upgrading the EasyBake Flutter mobile app (`apps/easy_bake_mobile`) version. The app uses `apps/easy_bake_mobile/pubspec.yaml` as the single source of truth for versioning:
- Android (`android/app/build.gradle.kts`) reads `flutter.versionName` and `flutter.versionCode` from `pubspec.yaml`.
- iOS (`ios/Runner/Info.plist`) reads `$(FLUTTER_BUILD_NAME)` and `$(FLUTTER_BUILD_NUMBER)` from `pubspec.yaml`.
- Runtime UI (the splash screen in `lib/main.dart`) reads the version dynamically via `package_info_plus` (`PackageInfo.fromPlatform()`).

## Steps

1. **Read the current version**:
   Open `apps/easy_bake_mobile/pubspec.yaml` and check the `version:` field (format: `<major>.<minor>.<patch>+<build>`, e.g., `1.0.0+1`).

2. **Compute the new version and build number**:
   - If the user specifies an exact version (e.g. `1.2.0`), use that for `<major>.<minor>.<patch>` (normalize `X.Y` to `X.Y.0` if needed for semver compliance).
   - If the user asks for a bump type without a specific number:
     - **Patch** (default for general "upgrade version" / bugfix releases): increment `PATCH` (`1.0.0` -> `1.0.1`).
     - **Minor** (new features): increment `MINOR` and reset `PATCH` to `0` (`1.0.1` -> `1.1.0`).
     - **Major** (breaking/milestone release): increment `MAJOR` and reset `MINOR` and `PATCH` to `0` (`1.1.0` -> `2.0.0`).
   - **Build number (`+<build>`)**: Always increment `<build>` by `1` (e.g., `+1` -> `+2`) unless the user explicitly provides a build number. Store submissions (Google Play / App Store Connect) require a strictly increasing build number.

3. **Update `pubspec.yaml`**:
   Edit only the `version:` line in `apps/easy_bake_mobile/pubspec.yaml` with the new `<major>.<minor>.<patch>+<build>` value.

4. **Verify**:
   - Confirm `apps/easy_bake_mobile/pubspec.yaml` has the exact expected `version:` line.
   - Do **not** hardcode version strings anywhere in `apps/easy_bake_mobile/lib/`.
   - Do **not** run `flutter test` or `flutter analyze` unless the user explicitly asks for it.

5. **Report**:
   Summarize the version change (`<old_version>` -> `<new_version>`) and note that Android, iOS, and the splash screen will automatically reflect the new version on the next build.
