# Fladder-Lite

A controller-first Jellyfin client for Android handhelds. Browse your own library, download media for offline use, and watch it without a dashboard or a maze of settings.

**An independent, GPL-3.0 fork of [Fladder](https://github.com/DonutWare/Fladder), based on v0.12.1.** Not an official Jellyfin or Fladder release.

## Download

[**Download Fladder-Lite for Android (ARM64)**](https://github.com/hawktocomet/Fladder/releases)

1. Open the most recent handheld preview in Releases.
2. Expand **Assets** and select `Fladder-Lite-arm64.apk` (not the source-code archive).
3. Open the APK on Android and allow installation from your browser if prompted.
4. Sign in to your Jellyfin server, then open Library.

This is a prerelease. Tested by the maintainer on a Retroid Pocket Duo Lite; other Android ARM64 handhelds, phones and tablets are candidates for testing, not yet certified. The app works independently of regular Fladder. Preview 7 and newer use a permanent signing key: update in place with newer version codes. **Do not uninstall to update:** uninstalling can remove local downloads and login data.

## What makes it Lite?

- Library first: open the actual Jellyfin collections, with the first collection highlighted and no dashboard, global search screen or recommendation feeds in the normal navigation.
- Artwork-first browsing: cycle Grid, Compact or List directly; sort titles A–Z, Newest or Year. The app remembers each library’s choices.
- Favorites: favorite a movie or whole TV show, then open Favorites from the main navigation. Seasons and individual episodes do not have favorite controls.
- Clean details: retain backdrops, logos, season covers, episode thumbnails, play/resume, download and watched state without cast/recommendation clutter.
- Offline first: labeled Download actions, Downloads management, and an automatic Offline Library when your Jellyfin server is unreachable.
- Choose internal storage or removable SD storage for new downloads. Existing downloads stay in their original location.
- Native Android playback (Media3/ExoPlayer) by default, including audio and embedded subtitle selection.
- D-pad and left-stick navigation; smooth focus scrolling; touch remains available.
- Minimal settings: one labeled Settings destination for server URLs, account switching, download storage and releases.
- Full-screen media playback and support for ordinary Android display switching.

## Controller controls

| Input | Library | Native video player |
| --- | --- | --- |
| D-pad / left stick | Navigate | Navigate visible controls |
| A | Select | Reveal controls; then select |
| B | Return to sidebar / back | Close picker, hide controls, then exit |
| X | — | — |
| Y | Item actions | — |
| Start | — | Play / pause immediately |
| L1 / R1 | — | Seek backward / forward 10 seconds |
| L2 / R2 | — | Previous / next item when available |
| Left / Right (overlay hidden) | — | Seek backward / forward 10 seconds |

Audio, Subtitles and Aspect are directly available in the player. The player automatically hides controls while playing; Fit, Zoom and Stretch do not require a new stream. Navigation and trigger support vary by controller driver and require device testing.

## Offline use

Download a movie, season, or episode while connected. Check progress in Downloads. When the server becomes unreachable, the Library view switches automatically to completed local downloads. Downloads honor your Jellyfin permissions. Reconnect to restore the online library.

For removable storage, choose Settings → Download storage before downloading. Keep removable storage inserted during playback. Do not clear app data or uninstall if you want to retain downloaded media.

## Help improve Fladder-Lite

- [Report a bug or request a change](https://github.com/hawktocomet/Fladder/issues).
- Include the APK version, Android version, device/controller model, Jellyfin server version, whether playback is online or offline, and steps to reproduce.
- Never post passwords, server access tokens, private URLs, signing secrets, or unredacted logs.
- [Release checklist and maintenance guide](MAINTAINING.md).
- [Technical notes and build instructions](HANDHELD-LITE.md).

The design goal is to keep the app small and predictable, not to implement every feature of upstream Fladder. Other platforms are not supported release targets at this stage.

## Credits and license

Fladder-Lite is derived from [DonutWare/Fladder](https://github.com/DonutWare/Fladder), with thanks to its contributors and the Jellyfin, Flutter and AndroidX Media3 projects. The original source, attribution and [GPL-3.0 license](LICENSE) are retained. Source for each released APK is available at its release tag in this repository.
