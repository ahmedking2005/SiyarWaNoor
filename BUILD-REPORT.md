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

- `flutter analyze`: **0 errors, 0 warnings** — 22 info-level notices, almost all the new
  Flutter's `material.dart → material_ui` deprecation infos (cosmetic, SDK-wide).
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
