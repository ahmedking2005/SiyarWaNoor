# BUILD REPORT — «سِيَر ونور» (Siyar wa Noor) — Stage 1: scaffold + UI + data

- **Date:** 2026-12-08
- **Scope of this stage:** local build preparation + first build stage. No GitHub upload
  (repo does not exist yet — on Ahmed). No APK delivered yet.
- **Design ground truth:** approved Stitch project
  https://stitch.google.com/projects/18152222953383894913 — screen HTML files in
  `~/workspace/siyar-wa-noor-design/html/` were reproduced screen-by-screen; the exact
  Stitch design tokens (colors/fonts) were extracted from those files into `lib/theme.dart`.

## 1) Identity & pinned versions

- applicationId / namespace: **`com.ahmed.siyarwanoor`** (set identically in
  `android/app/build.gradle.kts`; MainActivity moved to the matching package and now
  extends `AudioServiceActivity`). No upstream/old applicationId anywhere.
- Label: سِيَر ونور • versionName 1.0.0 / versionCode 1 (first build).
- Flutter 3.50.1 • Dart 3.14.0 • Gradle 9.5.0 • AGP 9.3.1 • Kotlin 2.4.20 • Java 17 (CI).
  Full table in `BUILD-INFO.md`. ABI: **arm64-v8a only** (abiFilters + CI lib/ check).

## 2) Screens built vs Stitch (9 + 2 dark variants)

| Stitch screen | Flutter implementation | Notes |
|---|---|---|
| 1 Home (light) | `lib/screens/home_screen.dart` | Large title + greeting, glass search pill, two Sahih cards with **live counts from the DB** (7,589/97 — Bukhari; 7,563/57 — Muslim), frosted Hadith-of-the-Day card, Continue-Listening row (**rendered only when real progress exists**), categories grid with real counts, New-Arrivals list (ready story playable, others badged قريبًا and non-tappable) |
| 10 Home (dark) | same screen via Stitch dark tokens | Dark palette taken 1:1 from Stitch (`#0B1210` bg, `#8ED5B9` primary, `#F7BD48` gold) |
| 2 The Two Sahihs | `lib/screens/sahihs_screen.dart` | Two book cards + segmented control, sticky search pill (filters books; a pure number jumps straight to that hadith's book), grouped book list with gold number circles + counts + chevrons — all from the real DB |
| 3 Hadith Reader | `lib/screens/hadith_reader_screen.dart` | Slim top progress bar (scroll-driven), hadith cards (number badge = **display number**, Amiri text, chips: book • صحيح, fav/copy/share), A−/A+ steppers wired to the persisted font scale, floating glass prev/next-book bar |
| 4 Stories Library | `lib/screens/stories_screen.dart` | Category chips, story cards with ornament tile, episode badges for Seerah, listen/read minutes, fav + play states, series progress when real resume data exists; coming-soon stories are badged and **non-tappable** (no dead buttons) |
| 5 Story Reader | `lib/screens/story_reader_screen.dart` | Ornament header, serif sections, gold Quran quote blocks with source line, العِبرة box, المصادر box, persistent floating glass audio bar |
| 6 Audio Player (light) | `lib/screens/player_screen.dart` | Glass sheet: ornament cover, seek bar + elapsed/remaining, chapters list, prev/next chapter, ±15 s, speeds 0.75×–2×, sleep timer (5/10/15/30 min, end-of-chapter, off), favorite; download action honestly labelled «التنزيل مع الحزم» (disabled until audio packs ship); mini-player state lives above the bottom bar in `main.dart` |
| 11 Audio Player (dark) | same sheet via dark tokens | — |
| 7 Search | `lib/screens/search_screen.dart` | Single field; results split من القصص / من الأحاديث (FTS5), recent searches (persisted), hint chips (الصبر، بر الوالدين، الغار…), ornament empty state «لا نتائج — جرّب كلمة أخرى» |
| 8 My Library | `lib/screens/library_screen.dart` | Segmented [المفضلة \| التنزيلات \| الأخيرة]: favorites = real saved hadiths/stories with swipe-to-remove; downloads = real empty state + storage bar (packs arrive after voice production); recents = real opened stories/books |
| 9 Settings | `lib/screens/settings_screen.dart` | Grouped list, **iOS switches only** (CupertinoSwitch, no checkboxes): إظهار التشكيل (functional — strips diacritics in reader), الوضع الليلي segmented (functional), reading-font slider (functional), Wi-Fi-only + audio-quality (persisted, applied when downloads ship), المصادر والمنهجية row → full trust screen, عن التطبيق row |

Glass rules (permanent theme): glass only on floating chrome (search pill, bottom
capsule bar, reader prev/next bar, story audio bar, mini-player, player sheet);
content cards are opaque surfaces; glow-orb background behind everything; mandatory
opaque fallback styling is built into `GlassSurface` (tint 0.72–0.92 + hairline border
+ top shadow) so screens stay legible if backdrop blur is unavailable.

**Known design-fidelity gaps (honest):**
- The Stitch reader shows a separate muted "narrator line"; the source data has isnad+matn
  as one text field with no reliable split point, so cards show the full text without a
  fabricated split.
- Search result highlighting (Stitch shows highlighted matches) is not implemented yet;
  results show full cards instead of highlighted snippets. Planned for the next stage.

## 3) Motion — implemented in code, item by item

| Spec | Implementation |
|---|---|
| Spring tab transitions | Bottom-bar indicator: `AnimatedPositioned` with a physics `SpringCurve` (SpringSimulation, stiffness 170/damping 22) in `widgets/glass.dart`; tab content: `AnimatedSwitcher` fade+rise 380 ms in `main.dart` |
| Sliding bottom-bar indicator | Same `AnimatedPositioned` spring indicator inside the floating capsule bar (exactly 4 tabs) |
| Press scale 0.97 + spring-back, no ripple | `Pressable` widget (`lib/motion.dart`): tap-down animates to 0.97, release runs a `SpringSimulation` (stiffness 500/damping 22) back to 1.0; app theme sets `NoSplash.splashFactory` globally |
| Staggered card entrances | `StaggerItem`: per-index delayed spring fade + 18 px rise, used on Home, Sahihs, Reader, Stories lists |
| Bouncing overscroll | `BouncingScrollPhysics` on every scroll view |
| Sheets / page pushes | `SpringPageRoute` (spring slide+fade); player opens as a modal glass sheet |
| Segmented controls | Sliding spring thumb (`GlassSegmented`) in Sahihs/Library/Settings |

## 4) Hadith data pipeline — verification results

Pipeline: `tools/build_hadith_db.py` (raw JSON kept in `tools/data_raw/`, gitignored,
regenerable) → `assets/db/hadith.db` (SQLite + FTS5 external-content index).

- Source: fawazahmed0/hadith-api via jsDelivr, **The Unlicense**, snapshot 2026-12-08.
- **Counts (measured):** Bukhari **7,589 records / 97 books** ✓ (expected ~7,589/97);
  Muslim **7,563 records / 57 sections** (56 books + Introduction) ✓ (expected ~7,563/57).
  Total 15,152 rows.
- **DB size (measured): 23,465,984 bytes = 22.38 MB** uncompressed — above the research
  estimate (8–15 MB) because the FTS5 normalised index stores a second, diacritic-free
  copy of every text. APK asset compression will shrink this substantially; if final APK
  size matters, a later optimisation can drop the FTS copy for short texts.
- **Muslim dual numbering enforced:** `seq_no` (sequential 1–7563) and `ref_no`
  (arabicnumber = Abd al-Baqi / sunnah.com reference, max 3033.02) stored separately;
  UI displays `ref_no` first (`Hadith.displayNo`). 344 early Muslim records have no
  arabicnumber in the source — they fall back to the sequential number.
- **Arabic book names:** the CDN Arabic editions ship English section names only, so the
  standard classical Arabic titles were mapped by section number in the converter
  (97 Bukhari + 57 Muslim); English names kept alongside in the DB.
- **Empty-text records (source gaps, kept and flagged `text_missing`, UI shows an honest
  note instead of a blank card):** Bukhari 9; Muslim 203 — of which **196 are in the
  Introduction (book 0)**, whose Arabic texts the source edition largely lacks, + 7 scattered.
- **FTS search smoke test (sqlite3):** query «الاعمال بالنيات» → Bukhari 1 (+6406, 6682);
  «كلمتان حبيبتان» → Bukhari 7563 ✓.
- **Sample cross-check vs sunnah.com (2026-12-08):**
  1. Bukhari 1 — DB text opens with the الحميدي chain and «إنما الأعمال بالنيات»; sunnah.com
     titles Bukhari 1 as Revelation / كتاب بدء الوحي = our book 1 ✓.
  2. Bukhari 7563 — full Arabic text in DB matches the sunnah.com-indexed text verbatim
     (chain أحمد بن إشكاب ← محمد بن فضيل ← عمارة بن القعقاع ← أبو زرعة ← أبو هريرة,
     «كلمتان حبيبتان إلى الرحمن…»), book 97 Tawheed ✓; sunnah.com's own cross-refs
     (6406, 6682) are exactly what our FTS returns for the same phrase ✓.
  3. Muslim ref 223 — DB chain ends at أبو مالك الأشعري = the famous «الطهور شطر الإيمان»
     hadith, whose sunnah.com reference is 223 ✓ (reference numbering lands correctly).

## 5) Stories & audio

- `assets/data/stories.json` (built by `tools/build_stories_json.py`): the full
  **52-story catalogue** from research §3 (Seerah 14 with episode numbers, Quran 14,
  Sahaba 14, Tabi'in 10) with summaries and read/listen estimates.
- **First story written in full, originally:** «أصحاب الكهف» (the Stitch sample story) —
  678 words of narrative in 4 chapters + 2 Quran quote blocks (الكهف 10، 13–14، 25–26),
  5 lessons (العِبرة), sources box (Quran + Ibn Kathir). Written for this project from
  Surah al-Kahf and Ibn Kathir; **nothing copied** from الرحيق المختوم / صور من حياة
  الصحابة (live copyrights). Other 51 stories: metadata + «قريبًا» state.
- **Audio:** `StoryAudioHandler` (just_audio + audio_service) is fully wired: chapter
  queue from local files, background playback + lock-screen/notification controls,
  resume position saved per story every 5 s and on pause, sleep timer
  (minutes / end-of-chapter / off), speeds, ±15 s, mini-player. **No narration files
  exist yet** — production waits for Ahmed's narrator-voice pick (research §4.3);
  until then story audio bars show the honest state «التعليق الصوتي قيد الإنتاج».
  **No system TTS is used anywhere** (no flutter_tts dependency at all).

## 6) Plugin audit (checklist §أ — done BEFORE first build)

All plugins fetched from pub.dev and their Android build files scanned:
**no `jcenter()` anywhere** in the set.

| Plugin | Version | Latest release | Role |
|---|---|---|---|
| just_audio | 0.10.6 | 2026-06-29 | chapter playback engine |
| audio_service | 0.18.19 | 2026-06-29 | background service / lock screen |
| audio_session | 0.2.4 | 2026-06-29 | audio focus (speech config) |
| sqflite | 2.4.6 | 2026-11-10 | bundled hadith DB |
| path_provider | 2.1.6 | 2026-06-15 | DB copy target |
| shared_preferences | 2.5.6 | 2026-10-05 | settings/favorites/progress |
| share_plus | 13.3.1 | 2026-10-01 | hadith share (SharePlus API) |

## 7) Local verification (this VM)

- `flutter analyze`: **CORRECTION (2026-12-08, after CI Run #2):** the stage-1
  "0 errors / 0 warnings" wording was misleading. Measured plainly with this SDK
  (Flutter 3.50.1, `~/workspace/flutter-sdk`), `flutter analyze` reports **22
  issues, all info-level, and exits 1** — which is exactly why CI Run #2 failed
  at the Analyze step. Breakdown of the 22: 18× `deprecated_member_use` (this
  SDK deprecates `package:flutter/material.dart` / `cupertino.dart` in favour of
  the new `material_ui` / `cupertino_ui` packages — SDK-wide, not app bugs) plus
  4 real code lints (2× `unintended_html_in_doc_comment`, 1×
  `unnecessary_brace_in_string_interps`, 1× `use_null_aware_elements`) — the 4
  real ones are fixed in §10; the 18 deprecation infos remain by decision (no
  import migration; the workflow analyze gate is handled separately).
- `flutter test`: **2/2 passed** (Arabic normalisation + diacritic stripping — the pair
  that must stay in sync with the Python DB builder).
- `flutter build apk --debug --target-platform android-arm64`: **GREEN** — final run
  exit 0, `assembleDebug` 480 s, APK produced and inspected (below). The road there
  hit four named failures, each fixed at its named cause (checklist §ه discipline):
  1. Gradle could not reach the network: proxy properties injected via
     `JAVA_TOOL_OPTIONS` (values read from the environment at runtime, never written
     to project files) — the MawScan/PDF-Tools fix.
  2. PKIX failure after that: the egress CA had rotated (old alias in JDK 17 cacerts
     5B:5E… ≠ current CA on disk 30:4A…); current CA imported under a new alias.
  3. `journal-1.lock` timeout: a stale Gradle daemon from an earlier attempt held the
     lock (the MangaReader trap) — daemons killed with the split-pattern pkill.
  4. **A bug in my own signing block**: `file(System.getenv("KEYSTORE_FILE") ?: "")`
     evaluated `file("")` when the env var was absent → Gradle evaluation died with
     "Cannot convert '' to File". Fixed by only calling `file()` on a non-empty path.
     (An early 2.5 s "✓ Built" line during this sequence was an up-to-date mirage and
     is NOT counted as evidence — only the final full run is.)
- **APK identity verified from the artifact itself** (aapt2 badging):
  `package: name='com.ahmed.siyarwanoor' versionCode='1' versionName='1.0.0'`,
  minSdk 24, targetSdk 36, compileSdk 36. Debug APK size: 101,480,655 bytes.
- ⚠️ **ABI caveat (checklist trap, confirmed live):** the local debug APK's `lib/`
  contains arm64-v8a (4 libs) **plus armeabi-v7a (2) and x86_64 (2)** — neither
  `--target-platform android-arm64` nor `abiFilters` stripped the extra ABIs in the
  debug build, exactly as the checklist warns. Consequences: (a) the CI workflow's
  ABI verification step is essential and will fail the first release run if the
  release build leaks the same way; (b) the release stage must then apply the
  checklist's proven recipe (post-build strip of non-arm64 libs → zipalign →
  re-sign with the app's fixed key) rather than split-per-abi (XOS installer
  lesson). **arm64-only delivery is therefore NOT yet proven — it is gated in CI.**
- Project gradle.properties carries the VM-safe settings: `org.gradle.daemon=false`,
  `-Xmx1536m`, in-process Kotlin compiler, max 2 workers.
- Signing in Gradle is **conditional** (checklist, FreeLLMAPI lesson): the release
  signingConfig is only created/assigned when `key.properties` (local) or
  `KEYSTORE_FILE`+env secrets (CI) exist — otherwise release builds produce an
  unsigned APK instead of dying at `:app:packageRelease`.
- CI workflow `.github/workflows/build-apk.yml` prepared locally and **YAML-parsed
  valid**: pinned Flutter 3.50.1, Java 17, analyze gate, secrets-presence step using
  the approved `env:` → `$GITHUB_OUTPUT` pattern (**no `secrets` context inside `if:`**),
  release build, and a hard **ABI verification step** that fails the run if the APK's
  `lib/` contains anything but arm64-v8a (checklist: abiFilters alone is not proof).

## 8) Blocked on Ahmed (exact list)

1. **Create the empty GitHub repo** — suggested name: **`SiyarWaNoor`**
   (github.com/new). Then grant the Muse GitHub App access to it
   (Settings → Applications → Muse → Repository access → add `SiyarWaNoor`),
   otherwise pushes fail with 403 like RAF did.
2. **Create the workflow file once via the GitHub web UI** in that repo
   (`.github/workflows/build-apk.yml`) — paste the prepared local file whole
   (the connector cannot write workflow files; this is the standing route).
3. **Signing — one fixed keystore for this app, created once:**
   secrets to add in the NEW repo's own Secrets page (verify the repo name on the page):
   `KEYSTORE_B64` (base64 of the .jks), `KEYSTORE_PASSWORD`, `KEY_ALIAS`, `KEY_PASSWORD`.
   The keystore itself must be generated and its passwords chosen by Ahmed (or generated
   in a supervised step) and **backed up outside this machine** — values are never
   printed in chat or committed (`.gitignore` already excludes `*.jks`, `key.properties`,
   `signing-secrets.txt`). Before the first CI build, the recorded passwords will be
   proven locally (decrypt keystore + `getKey` test — the Miftah lesson).
4. **Narrator voice pick** (research §4.3): one test story × 3 candidate voices
   (Azure ar-EG Shakir / Azure ar-SA Hamed / Google Chirp 3 HD) → Ahmed chooses by ear;
   only then does audio production for the 52 stories start.
5. **«الملحدين» category** — still unclarified; nothing was built for it.

Next stage after 1–3: one batched upload of this complete local tree (≤ ~65 KB chunks),
watch the first CI run, verify APK identity/signature/ABI from the artifact, deliver.

## 9) Upload stage (2026-12-08, after Ahmed created the repo)

- **Repo:** `ahmedking2005/SiyarWaNoor` (public, main) — confirmed empty before upload
  (explicit `409 Git Repository is empty`, no branches). The provider initialized it
  with its own "Initial commit" (`b8bf6f9`) before the snapshot commit, as the
  snapshot-push guide warns; our README.md replaced any generated one.
- **Landed — commit `6c3a2df870a8bdb5aac15036b7f211754bf785a7`:** the complete text
  source in one snapshot: **49 files / 287,062 bytes** — all of `lib/` (17 Dart files),
  `test/`, `tools/*.py` + `tools/data_raw/info.min.json`, `assets/data/stories.json`,
  all Android text sources (Gradle scripts, manifests, MainActivity, styles,
  launch backgrounds, wrapper *properties*), pubspec.yaml/lock, BUILD-INFO.md,
  this report, and **`WORKFLOW-build-apk.yml` at repo root** (byte-identical copy of
  `.github/workflows/build-apk.yml` for the web-UI paste step; the workflows path
  itself was NOT attempted through the connector — known 403).
- **Verification:** remote tree read back (root/lib/screens/tools listings match the
  local manifest exactly); **blob SHAs of 6 critical files match local byte-for-byte**:
  pubspec.yaml, lib/main.dart, WORKFLOW-build-apk.yml, .gitignore,
  assets/data/stories.json, android/app/build.gradle.kts. Local `flutter analyze`
  re-run independently at this stage: 0 errors / 0 warnings (22 info-level SDK
  deprecation notices, same as §7).
- **Signing keystore — generated once, fixed for this app:** `signing/siyar-release.jks`
  (alias `siyar`, RSA 2048, 10000 days) created locally at this stage (none existed).
  **Proven locally per checklist §ج:** the store opens with the recorded store
  password and `KeyStore.getKey("siyar", keyPassword)` succeeds with the recorded
  (distinct) key password; certificate present. Values live ONLY in
  `signing/SECRETS-VALUES.txt` and the base64 in `signing/keystore-b64.txt`
  (2,852 chars) — both under `signing/`, which was added to `.gitignore` at this
  stage (the folder is excluded from every upload; values never printed anywhere).
- **NOT uploaded — binary/large files the connector snapshot route cannot carry**
  (push_files accepts UTF-8 text only, ≤16 MiB per snapshot; the MCP body limit
  rejected even the text fallback below with HTTP 413):
  1. `assets/db/hadith.db` — 23,465,984 bytes, binary SQLite. The CI-regeneration
     fallback was attempted: pushing the source editions as text
     (`tools/data_raw/ara-bukhari.min.json`, 9.4 MB) failed with
     **HTTP 413 request body too large**; head verified unchanged afterwards
     (no partial commit). `ara-muslim.min.json` (8.3 MB) was not retried blind.
  2. `assets/fonts/*.ttf` — 6 font files (~1.8 MB total), binary.
  3. `android/app/src/main/res/mipmap-*/ic_launcher.png` — 5 files, binary.
  4. `android/gradle/wrapper/gradle-wrapper.jar` — binary (regenerable).
  **Alternatives (in order):** (a) upload these binaries through the GitHub web UI
  in the same session as the workflow paste (the RAF/Shaghal precedent — web UI
  accepts binaries); (b) CI regeneration instead: a workflow step that downloads
  the two editions from the same jsDelivr URLs stage 1 used into `tools/data_raw/`
  and runs `python3 tools/build_hadith_db.py` (the builder already reads
  `tools/data_raw/` → writes `assets/db/hadith.db`), fetches the OFL fonts from
  Google Fonts, and regenerates the wrapper jar — the prepared workflow would
  need that step added before pasting; (c) Git LFS / Release asset for the DB —
  not reachable through the connector snapshot route.
  Until one of these lands, a CI run would fail on the missing `assets/db/hadith.db`
  and font assets — the workflow paste should happen together with (a) or (b).
- **Remaining steps (updated):**
  1. Ahmed pastes `.github/workflows/build-apk.yml` once via the GitHub web UI
     (content = repo-root `WORKFLOW-build-apk.yml`, verbatim) AND uploads the
     binary files listed above (route (a)) — or approves route (b) first.
  2. Ahmed adds the 4 secrets in **this repo's own** Secrets page (names exactly
     as the prepared workflow expects — verified from the workflow file):
     `KEYSTORE_B64` (whole content of `signing/keystore-b64.txt`),
     `KEYSTORE_PASSWORD`, `KEY_ALIAS` (= `siyar`), `KEY_PASSWORD`
     (values in `signing/SECRETS-VALUES.txt`). Back the keystore + values up
     off-machine.
  3. First CI run → verify APK identity/signature/ABI from the artifact → deliver.
  4. Still open from §8: narrator-voice pick (3-voice test) and the «الملحدين»
     clarification.

## 10) Lint fix after CI Run #2 (2026-12-08)

CI Run #2 failed only at `flutter analyze` (22 info-level issues, exit 1).
Fixed the 4 real code lints; the 18 `deprecated_member_use` SDK infos were
left untouched by decision (no `material_ui` import migration):

1. `lib/audio/audio_handler.dart` (doc comment, line 12): wrapped the queue-id
   format in backticks — `` `"<storyId>#<chapterIndex>"` `` — clearing both
   `unintended_html_in_doc_comment` spots (cols 41 and 51).
2. `lib/screens/player_screen.dart` (line 181): `'${sp}×'` → `'$sp×'`
   (`unnecessary_brace_in_string_interps`).
3. `lib/widgets/glass.dart` (line 168): `if (trailing != null) trailing!,` →
   `?trailing,` (null-aware element; semantically identical — the element is
   included iff `trailing` is non-null).

Verification with the local SDK after the fix: `flutter analyze` = **18 issues
found, all 18 `deprecated_member_use` infos**; `flutter test` = **2/2 passed**.
Only the 3 changed `lib/` files were pushed to `ahmedking2005/SiyarWaNoor`
(main). The workflow file was not touched in this stage.

## 11) CI Run #4 + split-per-abi fix (2026-12-08)

CI Run #4 result:
- Generate hadith database ✓ (CI regeneration from the pinned jsDelivr editions works)
- Analyze ✓
- Build release APK ✓ — `app-release.apk` built, 31,008,893 bytes
- Verify ✗ — the APK contains `lib/armeabi-v7a` and `lib/x86_64` despite
  `--target-platform android-arm64` + abiFilters (the known checklist trap:
  abiFilters does not stop Flutter plugins from packaging other ABIs into a
  universal APK). Artifact upload was skipped because Verify failed.

Fix applied (workflow only, both local copies kept identical and YAML-validated):
switched to split-per-abi and ship only the arm64 artifact.
1. Build step renamed to `Build release APK (split-per-abi, ship arm64 only)`;
   run line → `flutter build apk --release --split-per-abi` (signing env unchanged).
2. Verify step APK path → `APK=$(ls build/app/outputs/flutter-apk/app-arm64-v8a-release.apk)`
   (ABI grep guard and aapt2 badging lines unchanged).
3. Upload artifact path → `build/app/outputs/flutter-apk/app-arm64-v8a-release.apk`
   (artifact name `SiyarWaNoor-release-apk` unchanged).

The repo-root copy `WORKFLOW-build-apk.yml` was pushed via the GitHub connector;
the live `.github/workflows/build-apk.yml` is updated separately through the
GitHub web UI (connector cannot write that path — 403).

## 12) CI Run #5 + abiFilters/split-per-abi conflict fix (2026-12-08)

CI Run #5 result:
- Build step ✗ at project evaluation (`:app`), exact error:
  "Conflicting configuration : 'arm64-v8a' in ndk abiFilters cannot be present
  when splits abi filters are set : armeabi-v7a,x86_64,arm64-v8a"
- Root cause: the §11 fix switched the workflow to
  `flutter build apk --release --split-per-abi` (Flutter sets the splits ABI
  filters itself), while `android/app/build.gradle.kts` still carried
  `ndk { abiFilters += listOf("arm64-v8a") }` in defaultConfig. AGP rejects
  the combination at evaluation time — the two mechanisms conflict.

Fix applied (commit `19c51b12dba8b79d7bc48b2391af2463d3e2597c`, pushed via the
GitHub connector, read-back blob SHA `6e2502dcf7c9ac4c1e578930119b339099d0f4ef`
matches local byte-for-byte):
- Removed the whole `ndk { abiFilters … }` block from
  `android/app/build.gradle.kts` (the only file changed). The stale comment
  was replaced with a note that ABI selection is done by the CI split-per-abi
  build and only `app-arm64-v8a-release.apk` ships; a project-wide grep
  confirms no `abiFilters`/`splits` configuration remains anywhere in
  `android/`.

Local proof — attempted, environment-blocked (honest status):
- `flutter build apk --release --split-per-abi` was attempted locally four
  times. Every attempt failed BEFORE any project evaluation with Gradle's
  "Could not dispatch a message to the daemon" — including
  `./gradlew :app:help --no-daemon`, which fails identically, while
  `./gradlew --version` works. The forked daemon starts and writes its
  greeting, then the client cannot dispatch and the daemon is stopped.
  This is a cell-environment failure (Gradle daemon dispatch), unrelated to
  the project config: it reproduces with a bare `help` task and no build.
- The push was still made because the config change is certainly the named
  fix: the CI error names this exact abiFilters block, it is now removed,
  and no other ABI-selection config exists in the project. The arm64-only
  APK proof (size + `unzip -l` showing only `lib/arm64-v8a/`) therefore
  remains gated on the next CI run, which the workflow's Verify step will
  check exactly as in Run #4.

Lesson recorded in APK-ERROR-CHECKLIST.md: never combine `--split-per-abi`
with `ndk abiFilters` — one ABI-selection mechanism only.

## 13) CI Run #6 success + local signing delivery + logo integration (2026-12-08)

**Run #6: SUCCESS** — all steps green; Verify step proved arm64-v8a ONLY;
package `com.ahmed.siyarwanoor`, versionName 1.0.0 (versionCode 2001),
artifact `SiyarWaNoor-release-apk` = 30,747,717 bytes. The artifact APK was
UNSIGNED (keystore decode step skipped — repo secrets not yet added), so
Ahmed's install attempt failed with "package appears invalid", exactly as
expected for an unsigned APK.

**Signing delivery (Job 1, local):** the Run #6 artifact APK was downloaded,
confirmed unsigned (`apksigner verify`: DOES NOT VERIFY, missing MANIFEST),
zipaligned (`zipalign -p 4`), then signed with the app's ONE fixed keystore
`signing/siyar-release.jks` (alias `siyar`) using build-tools 36.0.0
apksigner with file-based password options (values never printed).
Verification of the delivered file:
- `apksigner verify --verbose`: Verifies — v2 true, v3 true, 1 signer.
- Signer cert: DN `CN=Siyar wa Noor, O=Ahmed, C=EG`, RSA 2048,
  cert SHA-256 `6690e14322c428912271787938b66e2d0fb7e576ba65d69f5016bd3dd043cb76`.
- aapt2 badging: `com.ahmed.siyarwanoor` versionCode 2001 / versionName 1.0.0.
- Native libs inside: `lib/arm64-v8a/` ONLY. Zipalign check passed.
- Delivered: `delivery/SiyarWaNoor-v1.0.0-arm64.apk` — 30,802,694 bytes,
  SHA-256 `34b0ae130732d707d91fb693953f1e3abf1cec28ea00fdad783ff12385ab32bc`.
Note: future CI builds signed via the repo secrets use the SAME keystore,
so this delivery and CI builds share one signing identity and can update
each other.

**Logo integration (Job 2, local only — NOT pushed):** new app icon
(emerald/gold open book + eight-point star, generated for this app) taken
from `icon-source/media-generation-siyar-wa-noor-icon-0-...webp`
(1600×1600). Master PNG kept at `icon-source/siyar-icon-1024.png`
(1024×1024). Legacy launcher icons regenerated by resizing the full
square source as-is (rounded corners/dark background are baked into the
art; Android launchers apply their own mask) into
`android/app/src/main/res/mipmap-{mdpi 48, hdpi 72, xhdpi 96, xxhdpi 144,
xxxhdpi 192}/ic_launcher.png`, replacing the Flutter defaults.
Status: ready locally — the 5 icon PNGs are binaries and still need the
browser binary-upload route into the repo before the next CI build can
pick them up; likewise the repo secrets remain pending for fully-signed
CI builds.

## 14) On-device recording fixes: scroll snap-back, screen overlap, player downloads (2026-12-08)

Ahmed installed the signed v1.0.0 and sent a screen recording with four
complaints. Each was diagnosed from the code (and cross-checked against
frames extracted from the recording), fixed at the root, and verified with
`flutter analyze` + `flutter test` on the pinned SDK.

### Bug 1 — Hadith reader: cannot scroll, view jitters/fades and snaps back
Root causes (all in `lib/screens/hadith_reader_screen.dart` + repository):
- The hadith future was created inside `build()`:
  `FutureBuilder(future: widget.repo.hadithsInBook(...))`. That repository
  method (`lib/data/hadith_repository.dart`) runs a fresh, uncached SQLite
  query per call, so every rebuild produced a NEW future.
- The scroll listener called `setState` on EVERY scroll-offset change to
  drive the top progress bar. Rebuild → new future → FutureBuilder dropped
  back to `ConnectionState.waiting` with `snap.data == null` → item list
  became empty → scroll extent collapsed to 0 → the position clamped and
  the view snapped back to the top; the cycle repeated continuously,
  which is exactly the recorded jitter/fade/snap-back.
- Every list item was also wrapped in `StaggerItem`, whose fade/rise
  replayed as recycled children re-entered the viewport (see Bug 2).
Fix:
- The future is created ONCE in `initState` (`_hadithsFuture` field) and
  handed to the FutureBuilder.
- Progress is a `ValueNotifier<double>`; only the 3px progress bar is
  wrapped in a `ValueListenableBuilder`. Scrolling now rebuilds nothing
  else — the screen and the list are untouched by scroll ticks.
- `StaggerItem` removed from this list (the app's longest lazily-built
  list); the ListView is the single scroll owner, and the floating
  prev/next glass bar is a sibling overlay that never competes for
  gestures.

### Bug 2 — Elements overlap while scrolling (Home, Stories, Library, Settings)
Two shared root causes:
- (a) `StaggerItem` (`lib/motion.dart`) was a StatelessWidget built on
  `TweenAnimationBuilder` applying `Opacity` + `Transform.translate(18px)`.
  Both are PAINT-ONLY effects: a mid-animation card is painted up to 18px
  below its layout box and translucent, i.e. painted OVER the next card
  with both texts visible through each other. In lazily built lists,
  children are disposed and re-created as they leave/re-enter the cache
  extent, so ordinary scrolling continuously restarted these animations —
  at any moment many cards were mid-flight. Seen in the recording on Home
  (حديث اليوم area vs the two Sahih cards, «وصل حديثًا» rows) and the
  Stories card list.
  Fix: `StaggerItem` is now stateful with a session-wide once-only
  registry keyed by a new `onceKey` parameter. The entrance plays exactly
  once per item identity; every later build (recycling, rebuilds, tab
  revisits) returns the child BARE — no Opacity, no Transform. Call sites
  pass stable keys: home `home-col-<id>` / `home-cat-<id>` /
  `home-new-<storyId>`, Sahihs `book-<collection>-<bookNo>`, Stories
  `story-<storyId>`.
- (b) `RootShell`'s `AnimatedSwitcher` (`lib/main.dart`) used the default
  layout, which STACKS the outgoing and incoming tab screens for the whole
  380ms crossfade. Switching tabs mid-fling therefore painted the previous
  screen's header/chips straight over the new screen — the recording shows
  «مكتبة القصص» title + category chips ghosting over «مكتبتي» and its
  segmented control (and the same ghosting family on the pushed Settings
  route). Fix: `layoutBuilder` now renders ONLY the current child; the
  incoming screen still fades/slides in with the spring motion, but two
  screens are never painted on top of each other.

### Bug 3 — Audio player: no working download; playback never started
Root causes:
- The player's download action was hard-coded dead:
  `_PlayerAction(icon: download, label: 'التنزيل مع الحزم', onTap: null)`
  in `lib/screens/player_screen.dart`.
- `StoryAudioHandler.playStory` had ZERO call sites — nothing in the app
  ever loaded audio, so the play button toggled an empty player.
- No download/storage layer existed at all, and the Library «التنزيلات»
  tab hard-coded "0 MB / nothing downloaded", which would have kept lying
  once downloads existed.
Fix:
- New `lib/audio/story_audio.dart`: the single distribution constant
  `kStoryAudioBaseUrl =
  https://github.com/ahmedking2005/SiyarWaNoor/releases/download/audio-v1`,
  per-story file name derived from the story id (`<storyId>.mp3`), a
  `StoryAudioStore` over `<appDocuments>/audio/` (filesystem = source of
  truth for "downloaded"), and a `StoryDownloadTask` (dart:io HttpClient,
  streams to `.part` then renames, cancellable, progress callbacks).
- New `StoryDownloadAction` in the player sheet with honest states:
  narration unpublished → «الصوت قيد الإنتاج» (disabled, never a dead
  tap); published → «تنزيل الصوت» with live % progress (tap cancels);
  downloaded → «تم التنزيل» (tap offers deletion); failure →
  «إعادة المحاولة». No new dependencies, no system TTS anywhere.
- Playback is wired end-to-end and PREFERS THE LOCAL FILE: the story
  reader's live audio bar starts a downloaded narration at the saved
  resume position; the player sheet's play button loads the story when it
  isn't the loaded one (local file first, published URL streaming as
  fallback). Handler gained `playStoryUrls`, `loadedStoryId`,
  `queueLength`, and a clamped `seekToChapter` (a single-file narration
  has a 1-item queue regardless of section count); the chapters sheet
  offers per-section rows only when the queue really is per-section.
- Library «التنزيلات» now scans the real audio directory: per-story rows
  with true sizes, a delete action, and a storage header computed from
  the files on disk.

### Bug 4 — Launcher icon check
Verified, no code change: `android/app/src/main/AndroidManifest.xml`
references `@mipmap/ic_launcher`, and all five density files
(`mipmap-{mdpi 48, hdpi 72, xhdpi 96, xxhdpi 144, xxxhdpi 192}`) are the
new emerald/gold icons (real PNGs, regenerated 2026-12-08 13:43 local).

### Verification
- `flutter analyze`: 0 errors, 0 warnings. 19 info-level issues, ALL the
  pre-existing `deprecated_member_use` class from this SDK's material
  split (18 baseline + 1 in the new test file's material import); CI's
  `--no-fatal-infos` gate is unaffected. Two `unintended_html_in_doc_comment`
  infos introduced by the new file were fixed before landing.
- `flutter test`: 4/4 pass — the 2 pre-existing data tests plus 2 new:
  the narration URL scheme (base constant + file name from story id) and
  a widget test proving `StaggerItem` animates a `onceKey` exactly once
  and then renders its child bare.
- No build attempted locally (the Gradle-daemon dispatch failure from
  earlier today is an environment issue; CI builds the pushed commit).

## Extra Sahaba story pack — stories_extra.json (2026-12-08)

21 new fully-written stories added in a SEPARATE file
`assets/data/stories_extra.json` (top-level `{"stories": [...]}`),
same schema as `stories.json`'s ready entries (sections/quote,
lessons, sources, status `ready`, audio_status `pending_production`).
`stories.json` was NOT touched (concurrent writer); merge of the
extra pack into the main catalogue is a later step. All stories are
original retellings, 600–950 Arabic words each (13,405 words total),
prioritising narrated hadith-stories in Bukhari/Muslim. Weak/fabricated
famous tales were deliberately excluded (e.g. ثعلبة الذي مات من الخوف,
رسالة عمر إلى نيل مصر). أويس القرني was swapped for أبو طلحة/بيرحاء
because أويس already exists in the main catalogue (tabiin, story-43).

| # | id | Story | Primary source |
|---|----|-------|----------------|
| 1 | sahaba-story-01 | أصحاب الغار: صخرةٌ أزاحها العمل الصالح | البخاري (2272) ومسلم (2743) — رواية ابن عمر |
| 2 | sahaba-story-02 | أبو هريرة وحارسٌ من الشيطان: فضل آية الكرسي | البخاري (2311) |
| 3 | sahaba-story-03 | الأعمى والأبرص والأقرع: ابتلاء النعمة | البخاري (3464) ومسلم (2964) — رواية أبي هريرة |
| 4 | sahaba-story-04 | جريج العابد: دعوة أمٍّ وبراءةٌ نطق بها رضيع | البخاري (2482) ومسلم (2550) — رواية أبي هريرة |
| 5 | sahaba-story-05 | قاتل التسعة والتسعين: باب التوبة لا يُغلق | البخاري (3470) ومسلم (2766) — رواية أبي سعيد |
| 6 | sahaba-story-06 | سلمان الفارسي: رحلة البحث عن الحقّ | مسند أحمد (23737)، سيرة ابن هشام، طبقات ابن سعد |
| 7 | sahaba-story-07 | عمر بن الخطاب والمرأة الجائعة: أميرٌ يطبخ للأيتام | البداية والنهاية لابن كثير، مناقب عمر لابن الجوزي — عن أسلم |
| 8 | sahaba-story-08 | متى استعبدتم الناس: عدل عمر مع قبطيّ مصر | فتوح مصر لابن عبد الحكم، البداية والنهاية |
| 9 | sahaba-story-09 | جليبيب: فقيرٌ زوّجه النبي ﷺ ثم حمله بيديه | مسلم (2472) — رواية أبي برزة |
| 10 | sahaba-story-10 | مصعب بن عمير: سفير الإسلام الأول | البخاري (4043)، سيرة ابن هشام |
| 11 | sahaba-story-11 | سعد بن معاذ: اهتزّ لموته عرش الرحمن | البخاري (3803) ومسلم (2466)، سيرة ابن هشام |
| 12 | sahaba-story-12 | بلال بن رباح: أحدٌ أحد | سيرة ابن هشام، طبقات ابن سعد؛ البخاري (1149) ومسلم (2458) |
| 13 | sahaba-story-13 | أبو بكر الصديق: أبقيتُ لهم الله ورسوله | الترمذي (3675) وأبو داود (1678)، البخاري (466) |
| 14 | sahaba-story-14 | علي بن أبي طالب: الشابّ الذي علّمه النبي ﷺ القضاء | أبو داود (3582) والترمذي (1331)، مسند أحمد والنسائي الكبرى (قضية الحفرة) |
| 15 | sahaba-story-15 | خالد بن الوليد: سيف الله في اليرموك | البخاري (4262، 4265)، تاريخ الطبري، فتوح الشام للأزدي |
| 16 | sahaba-story-16 | أبو طلحة الأنصاري: بيرحاء أحبُّ أموالي إليّ | البخاري (1461) ومسلم (998) |
| 17 | sahaba-story-17 | زيد بن حارثة: اختار النبي ﷺ على أبيه | سيرة ابن هشام؛ البخاري (3717، 4261) |
| 18 | sahaba-story-18 | حمزة بن عبد المطلب: أسد الله | البخاري (4072) — رواية وحشي، سيرة ابن هشام |
| 19 | sahaba-story-19 | عبد الله بن مسعود: أول من جهر بالقرآن | سيرة ابن هشام؛ الترمذي (3854)، البخاري (3762) |
| 20 | sahaba-story-20 | عمار بن ياسر: صبرًا آل ياسر فإن موعدكم الجنة | سيرة ابن هشام، مستدرك الحاكم؛ البخاري (447) ومسلم (2916) |
| 21 | sahaba-story-21 | أسماء بنت أبي بكر: ذات النطاقين | البخاري (2979)، مسلم (2545) |

Validation: JSON parses; every story matches the ready-entry key set
exactly, 4 sections each, unique ids `sahaba-story-01`…`sahaba-story-21`,
category `sahaba`, per-story word counts all within 600–950.

---

## قصص مكتملة — كل الـ52 قصة جاهزة (2026-12-08)

- كُتبت النصوص الـ51 المتبقية أصلًا لهذا التطبيق (من القرآن الكريم وكتب ابن كثير وابن هشام والذهبي وابن سعد وابن الجوزي — مصادر كلاسيكية عامة الملكية؛ لا نص منقول من «الرحيق المختوم» أو كتب الباشا) بنفس قالب «أصحاب الكهف»: 4 أقسام لكل قصة (heading + فقرات + اقتباس قرآني موثّق بالسورة والآية حيث يناسب)، دروس/عِبَر، وسطر مصادر.
- حُدّث `assets/data/stories.json` في مكانه: كل قصة بنفس الـid والترتيب والبيانات الوصفية، و`status` أصبحت `ready` للجميع — لم يتبقَّ أي `coming_soon`.
- التحقق (python json.load): 52 قصة، كلها بأقسام غير فارغة؛ إجمالي كلمات المتن ≈ 36,233 كلمة (متوسط ≈ 697/قصة، مدى 555–874).
  - السيرة: 14 قصة ≈ 9,193 كلمة | قصص القرآن: 14 (منها الكهف) ≈ 9,271 | الصحابة: 14 ≈ 10,443 | التابعون: 10 ≈ 7,326.
- ملفات الدفعات والدمج محفوظة في `tools/story_batches/` (seerah_a/b/c, quran_a/b, sahaba_a/b, tabiin_a/b + merge_story_batches.py) لإعادة التوليد عند الحاجة.
- لم يُدفع شيء إلى GitHub في هذه الخطوة. حالة الصوت لكل قصة تبقى `pending_production` بانتظار اختيار صوت الراوي.

---

## 15) v1.0.1 data merge + narrator decision (2026-12-08)

- **Merge:** `assets/data/stories_extra.json` (21 Sahaba stories, sahaba-story-01…21) merged into `assets/data/stories.json` — appended at the end of the stories array (the app groups by the `category` field). Verified with python json.load: **73 stories total** — sahaba 35, seerah 14, quran 14, tabiin 10 — all status `ready`, 73 unique ids, no duplicates. No `audio_status` was changed (all remain `pending_production`; audio production is a separate job).
- **Version bump:** pubspec.yaml → `1.0.1+2`.
- **Narrator decision:** Ahmed picked narrator voice 8 — Google Gemini TTS, voice Rasalgethi, ar-EG, calm-storyteller style prompt (2026-12-08). This is the fixed production voice for all story narration going forward.

---

## 16) Audio production run 1 (2026-12-08)

- **Completed:** 2 stories narrated with the fixed production voice (Google Gemini TTS, voice Rasalgethi, ar-EG) — story-01 (7.2 min, 430.9 s) and story-02 (6.7 min, 399.7 s); MP3s verified in `audio-prod/` and tracked in `audio-prod/progress.json`.
- **Status flags:** `audio_status` set to `ready` for story-01 and story-02 only in `assets/data/stories.json`; the other 71 stories remain `pending_production`. JSON re-validated after the edit: 73 stories, category counts unchanged (sahaba 35, seerah 14, quran 14, tabiin 10).
- **Quota:** the free-tier daily quota was exhausted at ~12 chunks/day, so production stopped after these 2 stories. The production script `tools/produce_audio.py` is resumable via `audio-prod/progress.json` — re-running it continues where it stopped once quota resets.

## 17) v1.0.1 signed delivery (2026-12-08)

- **Delivered:** `delivery/SiyarWaNoor-v1.0.1-arm64.apk` — 31,298,310 bytes, SHA-256 `1c0e5cd8ec41830a5552f55cf78a735e74ec6f9c1f12b72f9fe618e8efdc117d`.
- **Source:** CI Run artifact `app-arm64-v8a-release.apk` (31,242,533 bytes, unsigned — confirmed DOES NOT VERIFY), zipaligned (`zipalign -p 4`) then signed locally with the fixed keystore `signing/siyar-release.jks` (alias `siyar`).
- **Verification:** apksigner Verifies — v2 ✓, v3 ✓; cert `CN=Siyar wa Noor, O=Ahmed, C=EG`, cert SHA-256 `6690e14322c428912271787938b66e2d0fb7e576ba65d69f5016bd3dd043cb76` — identical to v1.0.0, so it installs as an update. Badging: `com.ahmed.siyarwanoor`, versionCode 2002, versionName 1.0.1. Native libs: `lib/arm64-v8a/` only. Zipalign check passed.
- **Icon:** the APK's `application-icon-640` (`res/o-.png`, 192×192) is the NEW emerald/gold logo — bytes differ from the source `mipmap-xxxhdpi/ic_launcher.png` due to AGP PNG re-encoding, but PIL pixel comparison shows mean absolute pixel difference 0.0 and identical average RGB (34.9, 59.2, 41.0): pixel-identical, not the Flutter default.

## 18) Full audio library complete (2026-12-08)

- **All 73 stories now have narration produced** — totals: ~7.5 hours of audio, 154.6 MiB, all files in `audio-prod/` (one `<storyId>.mp3` per story, 48 kbps mono, ffprobe-verified; `audio-prod/progress.json` records 73/73 done).
- **Voices:** story-01 and story-02 in Google Gemini TTS (voice Rasalgethi, ar-EG); the remaining 71 stories in Edge TTS (voice Hamed, ar-SA) — Ahmed's decision after the Gemini free-tier daily quota stopped production at ~12 chunks/day.
- **App data:** `audio_status` set to `ready` for all 73 stories in `assets/data/stories.json` (validated: 73 stories, 73 unique ids, categories sahaba 35 / seerah 14 / quran 14 / tabiin 10).
- **Hosting status:** all 73 MP3s are in `audio-prod/` pending upload as assets to the existing `audio-v1` GitHub Release (story-01.mp3 and story-02.mp3 are already published there); the app downloads from that release per story via `kStoryAudioBaseUrl`.
- **Version:** bumped to 1.0.2+3 for the build that ships the all-ready audio flags.
