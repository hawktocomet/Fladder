# Fladder-Lite — Android handheld preview

Based on DonutWare/Fladder's v0.12.1, commit `2ff4b3cafb1a5ff40a12e7b57a3ca8b3d9e44bcd`.
This fork retains the upstream GPL-3.0 license, Jellyfin API, authentication, media details, and offline download engine.

## Scope

- Launch to Library; legacy dashboard path redirects to Library. The dashboard source is retained but unreachable through the client navigation.
- Actual Jellyfin libraries appear as tiles. Opening a library uses a dedicated browse route with no search box and no saved filters or facet queries. Movie, TV, music, and book libraries query their descendant media (movies, series, albums, books, etc.), with a same-library recursive fallback on empty results. Filesystem-style folders keep direct child navigation. Global search is not exposed in the normal Lite navigation or controller shortcuts. No homepage feeds or per-library recommendation queries.
- Downloads is a top-level management destination while connected to Jellyfin. When Jellyfin cannot be reached, Library becomes Offline Library and shows only completed, locally stored media for the current account. Reconnect automatically restores the online library; reachability is checked on network change and every 20 seconds. Labeled Download buttons are primary actions beside/under Play on movie, show, season, and episode pages, and the first action in the item menu. Account permissions are initialized using the authenticated user endpoint even without a dashboard; unknown or denied permissions are explained rather than hiding the control. New downloads still honor the Jellyfin account and item permissions. The offline engine and existing absolute download paths are preserved; new downloads use the configured available storage. No automatic move or copy of old media is performed.
- Search, filters and management remain available, with filters collapsed initially. Settings is reduced to the server URL, optional local server URL, download storage selection (internal or app-specific removable SD on Android; existing downloads stay put), account switching, and a release-page link; player, interface, profile, and administration pages are not in the settings navigation.
- The Android status bar is hidden by default throughout browsing and playback (native window-insets policy, including modern enforced edge-to-edge Android). Normal bottom navigation remains available; immersive media views hide it while their controls are hidden. The system can reveal bars transiently by swiping from an edge.
- Android Native (ExoPlayer) is always selected on Android, including for existing users, because player-engine selection is no longer exposed.
- Android package: `io.github.hawktocomet.fladderlite`; scheme: `fladderlite://`. It installs separately, so existing Fladder login and downloads remain in the original app.
- Android 12+ light and dark themes suppress the duplicate native full-window controller focus highlight; individual Flutter focus rings remain enabled.
- D-pad / left stick: navigate; A: select; B: focus left pane from the library grid, otherwise back; Y: selected-item options; hold A: item options where supported; Start: play/pause in the native player.
- D-pad/left-stick hold repeats are bounded to about five moves per second after an initial 400 ms hold; no repeated face-button actions. Focused items scroll only as far as needed, with an eased 200 ms transition. Detail actions use spatial rather than flattened row traversal.
- Native playback: A reveals controls and then selects; B dismisses options/controls before leaving; Audio, Subtitles and Aspect are direct controls; X/Y are unassigned in playback; Start toggles play/pause without revealing the overlay; L1/R1 seek by ten seconds; left/right seek with the overlay hidden; L2/R2 select previous/next queued media when available. Menus are inline, close on selection, and restore the invoking control's focus. The separate speed and chapter pickers are no longer exposed. Aspect choice is retained for the current app process. Touch remains usable.
- The original server administration source remains untouched, but the administration interface is not linked from the simplified settings.

## Build

Use pinned Flutter from `.fvmrc`, Java 21, Android SDK platform 37 and the project's Gradle wrapper version.
```bash
flutter pub get
flutter analyze --no-fatal-infos --no-fatal-warnings
flutter test test/handheld_focus_test.dart test/handheld_navigation_test.dart test/pip_manager_test.dart test/library_browse_test.dart test/offline_library_test.dart test/offline_download_button_test.dart test/download_storage_test.dart test/handheld_system_bars_test.dart
flutter build apk --release --flavor production --target-platform android-arm64 --build-name=0.12.1-lite.10
```


The `Fladder-Lite Android` workflow builds an ARM64 APK, verifies its signing certificate, and publishes the APK, checksum and certificate fingerprint. Preview 7 establishes a persistent release signing identity. No CI release may fall back to a debug signing key. To set this up, the repository owner must run `scripts/setup_android_signing.sh` on a trusted computer with GitHub CLI, JDK and OpenSSL installed. The script creates a single private key locally (outside the repository), uploads three encrypted Actions secrets, and refuses to overwrite existing configuration. Back up the private key and password securely; losing them permanently prevents ordinary in-place Android upgrades. Do not commit or share them.

Preview 6 and earlier CI APKs used ephemeral debug keys. Preview 7 may require one final reinstall if Android reports a signing mismatch; uninstalling erases app-local settings and downloads (including app-specific SD files). Later APKs signed by the same permanent key can upgrade in place, assuming an increasing version code and the same application ID. Do not uninstall the original Fladder. Test upgrades from one permanently signed preview to the next on the Retroid before calling the process physically validated.

## Retroid acceptance checklist

1. Install beside regular Fladder; sign in to Jellyfin or use Quick Connect.
2. Confirm Library contains only server libraries. Open a collection with at least 100 items; D-pad across rows and scroll down/up; verify A selects exactly once and B focuses Library in the left pane and Right returns to the previously focused poster.
3. Select a TV season, episode and movie with controller only; long A or Y opens an item menu. Check that downloads/track/subtitle options are reachable.
4. Download a movie and episode; verify download progress and completion in Downloads, confirm that disconnecting Wi-Fi or stopping Jellyfin on the same network automatically changes Library to Offline Library. Open each downloaded movie/episode; confirm video/audio/subtitles, resume and deletion. Reconnect and verify Library restores the Jellyfin views.
5. Default player shows Native. Verify Start play/pause, left/right seek with controls hidden, A select controls, B dismisses controls then exits, and focus returns to the media details.
6. Switch from controller to touch and back without lost focus or phantom double activation.
7. Check login, settings, dialog dismissal, library sorting, favorites through item actions, and playback resume.

8. With an SD card inserted, change Settings > Download storage to the SD card, download another item, and verify both old and new files play offline. Eject the SD card (while idle), confirm internal files survive and SD files are temporarily unavailable, reinsert, and verify previously downloaded SD media reappears. Switch back to internal storage and verify a new download uses it.

9. Upgrade from permanently signed Preview 7 without uninstalling; confirm the Jellyfin login and existing downloads survive. Check the top system status bar is hidden on launch, in browsing/settings, after opening/closing the keyboard, after playback, and after background/resume. Bottom Android navigation remains usable and system bars can be temporarily revealed.

10. On the Retroid in light and dark Android system themes, navigate using the controller. Verify there is no green outline around the entire app, while focused posters and buttons still show their individual selection ring.

11. Preview 10: test the direct Audio, Subtitles and Aspect buttons with touch and D-pad, including long track lists, selection, and B to dismiss. Confirm first A only reveals, Start does not reveal the UI, and menus do not time out. Verify L2/R2 work with online and downloaded-only queues and do not double-skip, including first/last item. Check both Retroid displays. Confirm the new app name and release link; update in place without clearing data.

Actual device validation is required before calling this a stable release.


### Preview 11 validation

- Verify the visible Grid / Compact / List button at collections, inside each library, on Favorites, seasons, episodes and the Offline Library. Defaults are artwork grids except episodes, which start in thumbnail list view. Independent view choices persist across restarts.
- Verify A–Z, Newest and Year on individual libraries, Favorites and Offline Library without searching; large favorites collections paginate. Check switching views does not trigger server queries.
- Favorite/unfavorite a movie and a series, from details and item actions. Favorites must list those whole works only. Do not delete pre-existing Jellyfin episode/season favorites. B should return to the side pane on library and Favorites grids.
- Open a show, season and episode; check backdrop/logo/cover/thumbnail artwork, actual episode order, all play/resume, download and watched actions, special features if available, D-pad traversal with both display sizes, and offline fallback. Confirm screens do not contain actor/recommendation rows or duplicate sibling-episode feeds.
- Verify in-place upgrade preserves downloads, server login, native player choices and the signing certificate.


### Preview 12 validation

- Cold launch with the controller untouched: the first Jellyfin library has a visible focus outline, even if Android starts in touch mode. Moving focus must not be reset by normal rebuilds.
- Check the labeled Library, Favorites, Downloads and Settings navigation on both screens; no hamburger, global search shortcut, duplicate Settings or routine refresh icon. Loading and retry-on-error remain available, and offline reconnect is automatic.
- Open a movie/show/episode; press Down to the overview or episode rows and Up back to the playback actions. Expand a long overview, scroll, and return without getting stranded. The artwork and essential play/download/watched controls remain. The touch Back button remains; type-specific item menu is removed from video detail headers.
- Open Audio and Subtitles with controller A and touch; neither picker should flash open and dismiss. Navigate long lists, select an actual track, reopen and verify the selection, toggle subtitles Off and back on, and check audio/video stay enabled. Repeat for direct play, offline files, next/previous episode, and external subtitles where available. Native source guards supplement physical validation; they do not simulate playback.


### Preview 13 release-candidate validation

- Move through the labeled left rail: only the rounded blue focus outline should appear, not a second gray rectangular layer.
- Open Specials (season zero) with one or more episodes; navigate Down to the first item, then Up to the controls in List, Grid and Compact layouts. Test a normal long season too, on both displays.
- Stream an episode, watch or seek well into the middle, exit with B and immediately reopen it. Resume and restart should be offered according to the saved timestamp. Resume should seek to the checkpoint; restart should begin at zero. Repeat after closing and reopening the app.
- Repeat with an already-downloaded episode with the server unreachable, including an individual episode whose parent metadata is not cached. Check position recovery after reconnect. Jellyfin's configured resume thresholds apply to streams; offline playback retains the existing 5%/90% thresholds for known runtimes.
- Recheck previous/next, audio/subtitles, offline downloads, aspect ratio and in-place APK update before promoting to the first stable release.

### Preview 14 validation

- Confirm once; verify whole-series, season, episode and movie downloads start automatically. Check scope, duplicate requests, existing downloads, failed enqueue, interruption and recovery. Existing media is not moved or deleted.
- Play a downloaded title while Jellyfin is reachable, then with Jellyfin unreachable (including Wi-Fi still connected). No playback-type chooser should appear; verify direct streaming, server-negotiated transcoding and local playback. Test actual decoder/connection failures separately.
- Navigate up/down in seasons without an overview, with one episode, and with many episodes/specials. Test both directions and scroll fallback; repeat in Grid, Compact and List layouts. Ensure dialogs still keep their own focus.
- Confirm sidebar logo and clock, and player clock/battery/charging state immediately left of Close. They must not be focus targets; player status hides with overlay. Check small and large displays, sleep and wake.
- Before stable release, run the full MAINTAINING.md qualification checklist, including multiple servers/accounts, download interruption/recovery, sleep/display changes and actionable failure messages.
