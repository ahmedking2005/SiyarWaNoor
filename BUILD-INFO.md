# BUILD-INFO — «سِيَر ونور» (Siyar wa Noor)

Pinned tool versions (recorded beside every build, per APK-ERROR-CHECKLIST §ب):

| Tool | Version | Source |
|---|---|---|
| Flutter | 3.50.1 (stable) | local SDK ~/workspace/flutter-sdk + CI flutter-action pin |
| Dart | 3.14.0 | bundled with Flutter 3.50.1 |
| Gradle (wrapper) | 9.5.0 (`gradle-9.5.0-all`) | scaffold-generated |
| Android Gradle Plugin | 9.3.1 | scaffold settings.gradle.kts |
| Kotlin | 2.4.20 | scaffold settings.gradle.kts |
| Java (CI) | 17 (temurin) | workflow setup-java |
| compileSdk / targetSdk / minSdk | 36 / 36 / 24 (measured via aapt2 on the local debug APK) | flutter.* defaults of Flutter 3.50.1 |

Identity:
- applicationId: `com.ahmed.siyarwanoor` (namespace identical; no upstream id anywhere)
- App label: سِيَر ونور
- versionName 1.0.0 / versionCode 1 (first build)
- ABI: arm64-v8a only (abiFilters in app module + CI lib/ verification step)

Bundled data:
- assets/db/hadith.db — SQLite + FTS5, built by tools/build_hadith_db.py from
  fawazahmed0/hadith-api (Unlicense) snapshot downloaded 2026-12-08.
  Measured: 23,465,984 bytes (22.38 MB) uncompressed; APK asset compression applies on top.
- assets/data/stories.json — built by tools/build_stories_json.py (52-story catalogue).

Fonts (open licences, bundled for offline): Amiri (OFL) Regular/Bold,
IBM Plex Sans Arabic (OFL) Regular/Medium/SemiBold/Bold.
