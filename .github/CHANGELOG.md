# Changelog

All notable changes are listed here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and versions follow
[Semantic Versioning](https://semver.org/).

## [Unreleased]

## [1.0.4] - 2027-01-02

### Added
- An Opera extension build, compatible with Opera and Opera GX.
- A Windows app: the same downloads with a tray icon, banners, sounds, launch
  at login, the Recycle Bin, File Explorer and Windows' own proxy settings.
  Closing the window leaves Haul in the notification area, and the menu bar
  commands are available under Control.

### Changed
- On a Mac, closing the window also takes Haul out of the Dock. It keeps running
  in the menu bar.
- The menu bar menu lists running downloads with their progress, says when one
  needs attention, and opens the last finished file and Settings.
- Every unfinished download has a cancel button on its row, next to pause.
- Finished downloads are plain rows with a small tick, so the running ones
  stand out. Each running download shows its speed in a column of its own.
- Settings are grouped, and everything about the browser is in one pane.

### Fixed
- Clicking the menu bar icon opens its menu. It did nothing before.
- Starting the browser no longer sends old downloads to Haul again. It also
  deleted the copies the browser had saved.
- A second download from the same site no longer sits on "connecting" while
  another one is using every connection.
- A download that cannot resume and keeps dropping now fails after the usual
  number of tries instead of starting over forever.
- Pausing or cancelling a download that cannot resume, or one whose server has
  gone quiet, takes effect at once.
- An unexpected error fails that one download, with Retry and Cancel, instead of
  freezing the whole list until Haul restarts.

## [1.0.1] - 2026-11-16

## [1.0.0] - 2026-11-16

First public release.

### Added
- Segmented downloads over up to 8 connections, with pause, resume, retries,
  a queue, a speed limit, proxy and site-login support.
- A macOS app with a menu bar icon, banners and sounds, launch at login and a
  setting to keep the Mac awake while downloading.
- A Chrome and Firefox extension that hands browser downloads to the app,
  with a "Download with Haul" link menu and lists that follow the app's
  Settings.
- A user guide in Settings, About, Help.
- Update notifications: once a day (optional) Haul checks GitHub for a newer
  version and shows what's new, with a button that downloads the new DMG.
