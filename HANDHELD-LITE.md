# Fladder Lite — Android handheld preview

Based on DonutWare/Fladder's v0.12.1, commit `2ff4b3cafb1a5ff40a12e7b57a3ca8b3d9e44bcd`.
This fork retains the upstream GPL-3.0 license, Jellyfin API, authentication, media details, and offline download engine.

## Scope

- Launch to Library; legacy dashboard path redirects to Library. The dashboard source is retained but unreachable through the client navigation.
- Actual Jellyfin libraries appear as tiles, with direct entry into upstream content grids. No homepage feeds or per-library recommendation queries.
- Downloads is a top-level destination when the account can download or already has synced items. Its existing download storage, file handling and player integration are preserved.
- Search, filters and management remain available, with filters collapsed initially. Settings are accessible directly from Library and the existing navigation chrome.
- Android Native (ExoPlayer) is the default for new settings; explicit player preferences remain respected.
- Android package: `io.github.hawktocomet.fladderlite`; scheme: `fladderlite://`. It installs separately, so existing Fladder login and downloads remain in the original app.
- D-pad / left stick: navigate; A: select; B: Android back; X: search (Flutter screens); Y: selected-item options; hold A: item options where supported; Start: play/pause in the native player.
- Left-stick navigation has hysteresis and bounded repeat; touch works without a second tap after controller input.
- The original server administration dashboard is intentionally retained: it is unrelated to the user's main browsing dashboard.

## Build

Use pinned Flutter from `.fvmrc`, Java 21, Android SDK platform 37 and the project's Gradle wrapper version.
```bash
flutter pub get
flutter analyze --no-fatal-infos --no-fatal-warnings
flutter test test/handheld_focus_test.dart test/pip_manager_test.dart
flutter build apk --release --flavor production --target-platform android-arm64 --build-name=0.12.1-lite.1
```

The `Fladder Lite Android` workflow builds an ARM64 APK and uploads its checksum. A release build uses the upstream key.properties if supplied; without it, the build uses the Android debug signing key for this test preview. CI debug keys may differ between runs, so later APKs might require uninstall/reinstall. Do not uninstall the original Fladder. A persistent fork signing key is needed before distributing production upgrades.

## Retroid acceptance checklist

1. Install beside regular Fladder; sign in to Jellyfin or use Quick Connect.
2. Confirm Library contains only server libraries. Open a collection with at least 100 items; D-pad across rows and scroll down/up; verify A selects exactly once and B returns to the previously focused tile.
3. Select a TV season, episode and movie with controller only; long A or Y opens an item menu. Check that downloads/track/subtitle options are reachable.
4. Download a movie and episode; verify download progress and completion in Downloads, open each after disconnecting Wi-Fi, confirm video/audio/subtitles, resume and deletion.
5. Default player shows Native. Verify Start play/pause, left/right seek with controls hidden, A select controls, B dismisses controls then exits, and focus returns to the media details.
6. Switch from controller to touch and back without lost focus or phantom double activation.
7. Check login, settings, search keyboard, dialog dismissal, library filtering, favorites through item actions, and playback resume.

Actual device validation is required before calling this a stable release.
