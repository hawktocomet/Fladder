# Fladder-Lite maintenance and release guide

## Product scope

Android ARM64 handhelds first; controller and touch, library browsing, native playback, and dependable offline downloads. Do not reintroduce dashboard feeds or broad settings by default. Preserve display switching and Android activity lifecycle behavior. Other Android form factors are welcome for testing without claiming support before qualification.

## Release gate

Use two or more ordinary-use preview iterations before promoting the first stable release. Test on the Retroid Pocket Duo Lite (both screens) and, if possible, at least one other Android ARM64 model/controller. Record the build, OS and Jellyfin versions and pass/fail results. A signed CI build is not a physical validation.

- Fresh install beside upstream Fladder; login/password and Quick Connect; account switching; library permissions.
- Large movie/show libraries; seasons/episodes; search; spatial focus; A/B and left stick; touch/controller switching.
- Native direct play and a server-transcoded item, multiple audio tracks, embedded subtitles, Fit/Zoom/Stretch, intro/credits, resume and position reporting.
- Hidden/visible overlay, Start, A/B, L1/R1, L2/R2 at first/last episode and rapid presses. Confirm episode transitions in the downloaded-only queue.
- Internal and SD downloads; low storage; interrupted download/retry; pause/sleep/resume; loss of Wi-Fi and server-only outage; offline relaunch, playback, deletion and online recovery.
- Watch offline then reconnect: confirm the expected watched status and resume position, including any server conflict behavior.
- Switching displays, background/resume, lid/sleep where the device permits it, and switching between touch and controller.
- Upgrade from a previously permanently signed preview without uninstalling. Confirm login, existing download paths/content and resume survive. Compare APK certificate fingerprint and increasing Android versionCode.

Close release-blocking defects, link the tested commit and keep a concise list of known limitations. Do not mark an untested device or feature supported.

## Build and publish

The `handheld-lite` branch is the fork's Android development branch. Pushes run the Fladder-Lite Android workflow: regression tests, ARM64 release build, permanent certificate check, checksums, then prerelease publication. Source and APK are associated by the release tag. Keep the APK filename stable and keep old release tags immutable.

For each new preview increment the preview number in the workflow (version name and tag) and set accurate release notes before pushing. Do not republish an existing tag to different code. A failed job can be rerun if it has not published the tag. Preview numbers and Android version codes must both increase.

For the first stable version, choose a separate public version (proposed v1.0.0), record the upstream baseline and physically validated commit, and update the release notes and workflow deliberately. Keep the same application ID, APK signing key and monotonic version code. Do not automatically publish a stable release from an unvalidated push.

## Owner responsibilities

- Keep the original permanent signing keystore/password securely backed up, separately from this repository. Do not rotate the key casually; existing installs depend on it. CI secrets are encrypted, but they are not a substitute for a recoverable backup.
- Review issue reports and prioritize regressions, crashes, offline data loss, and security fixes. Request redacted reproduction details, never credentials or tokens.
- Periodically review the upstream Fladder and Jellyfin changelogs for important fixes, particularly authentication, offline database and native playback changes. Cherry-pick or port carefully; do not blindly merge upstream UI changes. Test the release gate after dependency/server API updates.
- Keep support scope explicit, release notes accurate and GPL-3.0 attribution and tagged source available. Avoid promises to support all devices or release on a fixed schedule.

The owner does not need to manually compile APKs. CI builds and signs them; the maintainer's most valuable contribution is real-device testing, deciding what is important, and reporting reproducible issues.
