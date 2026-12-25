# Meteora Music for Linux

> **Early beta — work in progress. This port needs a lot of work.**
> It is an incomplete, rough Linux port of Meteora Music for testing and feedback —
> not a finished app. Features are missing, rough edges are expected, and the code,
> UI and file layout may change without notice.

A lightweight Linux port of Meteora Music, built with **Python 3 + PySide6 (Qt Quick)**.

## What works in this early beta

- Jellyfin sign-in (saved session), music-library picker
- Home with greeting, waveform hero, recently added album grid
- Albums, Artists, progressive Songs loading, and combined Search
- macOS-inspired sidebar and top bar, rounded artwork masks (MultiEffect)
- Album and artist detail pages
- Queue actions: Play Next, Play After Current Album, Add to Queue, with confirmation toast
- Player bar and a full-window Now Playing screen
  - centered hero view
  - Lyrics view (raw over the background, synced line highlighting)
  - Up Next queue panel (tap a row to jump)
  - close and fullscreen toggle
- Audio-quality card built from Jellyfin stream facts (codec, bit depth, sample rate, channels, bitrate)
- Launch animation and bundled startup chime

## Known gaps — this beta needs a lot of work

- **Downloads is only a placeholder page.** Offline support is not implemented.
- There is no settings/preferences screen.
- Keyboard shortcuts and accessibility polish are incomplete.
- Packaging is manual: no `.deb` / `.rpm` / Flatpak / AppImage, desktop entry or installer yet.
- Jellyfin playback start/progress/stop reporting exists in `meteora/api.py` but the UI does not send it yet.
- Only a narrow Linux setup has been tried so far (an Ubuntu ARM VM, plus offscreen smoke checks).
  Other distros, display servers and audio setups are untested. On Ubuntu ARM audio required a
  WirePlumber drop-in that disables ACP for the Virtio ALSA card.
- Several macOS features are absent (Download button, real offline section, platform integrations),
  and visual parity is still being refined.
- A 2006 Core 2 Duo / 2 GB test attempt was too slow to be practical. Treat that hardware as
  unsupported for now; it likely needs a separate Lite edition.

## Requirements

Arch Linux:

```bash
sudo pacman -S --needed python pyside6 qt6-multimedia qt6-multimedia-ffmpeg
```

or use a virtualenv:

```bash
python3 -m venv .venv
.venv/bin/pip install -r requirements.txt
```

> **Core 2 Duo / old x86-64 CPU note:** the PySide6 6.12.1 wheel can crash with
> `Illegal instruction` in `shiboken6` because it uses newer x86-64 instructions.
> On the T5600 Arch laptop, the dynamic-linked **Arch `pyside6` package** works
> (it links the already-installed Qt 6.12). Prefer the pacman package there.
> Without sudo the packages can be downloaded and extracted, with
> `LD_LIBRARY_PATH` pointing at their `usr/lib` and `PYTHONPATH` at
> `usr/lib/python3.14/site-packages`.

## Run

```bash
./run.sh
```

or:

```bash
python3 main.py
```

On first launch, enter your Jellyfin server URL, username and password. The session
is saved in `${XDG_CONFIG_HOME:-~/.config}/meteora-music/config.json` with `0600`
permissions. Use **Sign out** in the sidebar to clear the saved session.

### Headless smoke test

The app can load and render with Qt's offscreen platform (no display required):

```bash
QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software python3 main.py
```

For automated environment-based sign-in when developing:

```bash
METEORA_SERVER=https://your-server METEORA_USER=you METEORA_PASS=secret \
  QT_QPA_PLATFORM=offscreen ./run.sh
```

`METEORA_CONFIG_DIR` overrides the config directory.

## Design notes

- The visual language follows the macOS app: app-mark sidebar with Library/Offline sections, a compact top bar with live search, and a round Now Playing shortcut.
- Album artwork, artist art, track thumbnails and the Now Playing cover use a `MultiEffect` alpha mask for proper rounded corners (Qt Quick's `clip` is only rectangular).
- Home uses a waveform-accented greeting hero and a responsive Recently Added grid.
- The bottom player bar is always present, showing a “Nothing Playing” state like macOS when the queue is empty.
- **Songs** are loaded one page at a time, sorted by title. Only the lightweight page
  is fetched first; audio-quality details are fetched for the current track on demand.
- **Album tracks** and search results already include media details, so their quality
  card is populated immediately.
- All network requests run on background threads with a small callback queue; the UI
  thread only talks to Qt and QMediaPlayer.
- Image URLs and stream URLs use Jellyfin's `api_key` query parameter, which avoids
  adding a network auth header to Qt's media requests.

## Project layout

```
main.py              entrypoint (QGuiApplication + QQmlApplicationEngine)
meteora/api.py       standard-library Jellyfin client + QML item normalisation
meteora/app.py       AppBridge: async I/O, queue, playback, lyrics, config
qml/                 Qt Quick UI (pages, cards, player, Now Playing, launch splash)
assets/              logo, chime, generated backdrop and glow
tests/test_api.py    pure unit tests (time/formatting, quality, lyrics parsing)
```
