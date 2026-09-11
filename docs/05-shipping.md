# 05 — Shipping to Google Play

## The thing that actually delays launch — start in week one

A **new personal developer account must run a closed test with ≥12 testers opted in for 14
continuous days** before applying for production access, and the application is then reviewed.
Plus ID verification (1–7 days, blocks publishing). Realistic: **3–5 weeks of calendar time**
that runs in parallel with development. The only way to lose it is not to start.

| Requirement | What it means |
|---|---|
| $25 + ID verification | One-time fee, real card (prepaid rejected). Government ID + verified email/phone. Do first. |
| 12 testers × 14 days | Opt-**ins**, not installs — they click the link and join; Google checks engagement. Opt-out restarts that tester's clock. **Recruit 15–18.** |
| Target API 36 | Required for new apps since 31 Aug 2026 (extension to 1 Nov possible in Console). Godot 4.7 handles it; verify `target_sdk` in the export preset at M0. |
| 16 KB page alignment | Enforced since Nov 2025. Godot ≥4.5 supports it. **Every bundled native `.so` (ads plugin!) must also be aligned** or the upload is rejected. Check with `check_elf_alignment.sh`. |
| AAB + Play App Signing | Mandatory. Google holds the app key; back up the upload keystore anyway. |
| Privacy policy URL + Data safety form | Required even if collecting nothing. With AdMob: declare advertising ID and device identifiers — read the SDK disclosure first. |
| Target audience | **Do not declare under-13** unless intended. Triggers Families policy (certified ad SDKs only, no personalized ads). A cartoon bear game will tempt you. Resist. |
| Also | IARC content rating, ads declaration, app-access notes if anything is gated. Android Developer Verification (separate program) rolls out from 30 Sep 2026 in some regions, global 2027. |

## Android toolchain

- **JDK 17** (Temurin). Higher works; 17 recommended.
- Android SDK via Android Studio's SDK Manager: Platform-Tools ≥35, Build-Tools 35.0.1,
  Platform 35, cmdline-tools latest, CMake 3.10.2.4988404, NDK r28b (28.1.13356709).
  Point Godot Editor Settings → Export → Android at the SDK path.
- Keystore: `keytool -v -genkey -keystore bearcamp.keystore -alias bearcamp -keyalg RSA -validity 10000`.
  Alphanumeric password only (special chars break export). **Back it up outside the repo.**
- Project → Install Android Build Template. Export preset with "Use Gradle Build" on.
  AAB for Play; APK for sideloading during development.
- Credentials via env vars `GODOT_ANDROID_KEYSTORE_RELEASE_PATH / _USER / _PASSWORD`,
  never in `export_presets.cfg`. `.gitignore` the keystore.
- Run `godot --headless --path . --import` before any export or the first build ships missing resources.

## Ads and analytics — the honest state of Godot (2026)

- **AdMob → Poing Studios `godot-admob-plugin`.** Actively maintained (v5, mid-2026), GDScript +
  C#, in-editor mock ads. One-person project (bus factor), but the best-supported option by far.
  Alternative: `godot-sdk-integrations/godot-admob`. Pick one; never both.
- **AppLovin MAX — avoid for now.** Official Godot plugin's last release ≈ Apr 2025; you would
  verify API 36 and 16 KB alignment yourself.
- **Unity LevelPlay — no Godot plugin exists.** Only as an adapter inside AdMob mediation later.
- **Analytics — roll our own.** No maintained Firebase Analytics for Godot. A tiny HTTP pipeline
  posting JSON to our own endpoint is less work than a stale fork. Events (≈8):
  `session_start`, `session_end(len)`, `milestone(m)`, `pad_purchased(id)`, `worker_hired(kind)`,
  `offline_claimed(amount)`, `ad_watched(placement)`, `first_kill_sec`.
- Play Billing (`godot-sdk-integrations/godot-google-play-billing`) is healthy if IAP ever comes.
  Not MVP.

## Ad design at launch

Rewarded only: double offline earnings; 2× meat for 60 s. **No interstitials** until retention
data exists — interstitials on a game with no D1 just accelerate uninstalls.

## Store listing (prepare from M8)

Screenshots are the fence shot (bears outside, camp inside) and the back-stack silhouette.
Title ≤30 chars, decide the real name before this step. Short description leads with the verb:
"Hunt bears, carry meat, build your camp."
