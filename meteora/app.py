"""Qt-facing state controller for Meteora Music for Linux.

All Jellyfin I/O is done on background threads; QMediaPlayer stays on the main
thread. A small queue of callbacks drained by a QTimer lets worker results
update Qt state safely without needing third-party async dependencies.
"""

from __future__ import annotations

import json
import os
import queue
import random
import threading
import traceback
import uuid
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from PySide6.QtCore import Property, QObject, QTimer, QUrl, Signal, Slot
from PySide6.QtMultimedia import QAudioOutput, QMediaPlayer

from . import api
from .api import JellyfinClient, JellyfinError, Session

EMPTY_LYRICS = {
    "lines": [], "synced": False, "empty": True, "attribution": "Lyrics from Jellyfin"
}


def _config_dir() -> Path:
    raw = os.environ.get("METEORA_CONFIG_DIR")
    if raw:
        path = Path(raw).expanduser()
    else:
        base = os.environ.get("XDG_CONFIG_HOME") or str(Path.home() / ".config")
        path = Path(base) / "meteora-music"
    path.mkdir(parents=True, exist_ok=True)
    return path


def _message(error: Exception) -> str:
    if isinstance(error, JellyfinError):
        return error.message
    return str(error) or "Something went wrong."


def _new_state() -> dict:
    return {
        "loggedIn": False,
        "loginBusy": False,
        "loginError": "",
        "userName": "",
        "serverName": "",
        "serverURL": "",
        "libraries": [],
        "libraryId": "",
        "loading": False,
        "loadingError": "",
        "recentAlbums": [],
        "albums": [],
        "artists": [],
        "songs": [],
        "songsLoading": False,
        "songsLoaded": False,
        "songsTotal": 0,
        "songsError": "",
        "page": "home",
        "album": {},
        "albumTracks": [],
        "albumTracksLoading": False,
        "albumTracksError": "",
        "artist": {},
        "artistAlbums": [],
        "artistSongs": [],
        "searchTerm": "",
        "searchAlbums": [],
        "searchArtists": [],
        "searchSongs": [],
        "searchBusy": False,
        "searchError": "",
    }


def _new_player() -> dict:
    return {
        "current": None,
        "index": -1,
        "queueLength": 0,
        "upNext": [],
        "isPlaying": False,
        "isBuffering": False,
        "duration": 0.0,
        "volume": 85,
        "error": "",
        "nowPlaying": False,
        "panel": "",
        "lyrics": dict(EMPTY_LYRICS),
        "lyricsState": "idle",
    }


class AppBridge(QObject):
    stateChanged = Signal()
    playerChanged = Signal()
    positionChanged = Signal()
    lyricIndexChanged = Signal()
    toastChanged = Signal()
    recentAlbumsChanged = Signal()
    albumsChanged = Signal()
    artistsChanged = Signal()
    songsChanged = Signal()
    albumTracksChanged = Signal()
    artistAlbumsChanged = Signal()
    artistSongsChanged = Signal()
    searchAlbumsChanged = Signal()
    searchArtistsChanged = Signal()
    searchSongsChanged = Signal()
    upNextChanged = Signal()

    def __init__(self, parent=None) -> None:
        super().__init__(parent)

        self._config_dir = _config_dir()
        self._config_path = self._config_dir / "config.json"
        self._config = self._read_config()
        self._device_id = str(self._config.get("deviceId") or uuid.uuid4())
        self._config["deviceId"] = self._device_id

        self._state = _new_state()
        self._player = _new_player()
        self._state_list_keys = (
            "recentAlbums", "albums", "artists", "songs", "albumTracks",
            "artistAlbums", "artistSongs", "searchAlbums", "searchArtists", "searchSongs",
        )
        self._list_signals = {
            "recentAlbums": self.recentAlbumsChanged,
            "albums": self.albumsChanged,
            "artists": self.artistsChanged,
            "songs": self.songsChanged,
            "albumTracks": self.albumTracksChanged,
            "artistAlbums": self.artistAlbumsChanged,
            "artistSongs": self.artistSongsChanged,
            "searchAlbums": self.searchAlbumsChanged,
            "searchArtists": self.searchArtistsChanged,
            "searchSongs": self.searchSongsChanged,
        }
        self._published_lists = {key: self._state.get(key) for key in self._state_list_keys}
        self._visible_state = {}
        self._visible_player = {}
        self._up_next: list[dict] = []
        self._up_next_signature = None
        self._session: Session | None = None
        self._client: JellyfinClient | None = None
        self._queue: list[dict] = []
        self._index = -1
        self._position = 0.0
        self._lyric_index = -1
        self._toast = ""

        self._lyrics_cache: dict[str, dict] = {}
        self._detail_cache: dict[str, dict] = {}
        self._tracks_cache: dict[str, list[dict]] = {}
        self._detail_inflight: set[str] = set()
        self._lyrics_loading_id: str | None = None

        self._catalog_generation = 0
        self._songs_generation = 0
        self._album_generation = 0
        self._search_generation = 0
        self._detail_back = "home"
        self._last_position_emit = 0.0

        self._results: queue.Queue = queue.Queue()
        self._poll_timer = QTimer(self)
        self._poll_timer.setInterval(40)
        self._poll_timer.timeout.connect(self._drain_results)
        self._poll_timer.start()

        self._toast_timer = QTimer(self)
        self._toast_timer.setSingleShot(True)
        self._toast_timer.setInterval(1900)
        self._toast_timer.timeout.connect(self._clear_toast)

        # Playback (main thread).
        self._audio = QAudioOutput(self)
        self._audio.setVolume(0.85)
        self._media = QMediaPlayer(self)
        self._media.setAudioOutput(self._audio)
        self._media.positionChanged.connect(self._on_position_changed)
        self._media.durationChanged.connect(self._on_duration_changed)
        self._media.playbackStateChanged.connect(self._on_playback_state_changed)
        self._media.mediaStatusChanged.connect(self._on_media_status_changed)
        self._media.errorOccurred.connect(self._on_media_error)

        self._visible_state = {key: value for key, value in self._state.items()
                               if key not in self._state_list_keys}
        for key in self._state_list_keys:
            self._visible_state[key + "Count"] = len(self._state.get(key) or [])
        self._visible_player = {key: value for key, value in self._player.items()
                                if key != "upNext"}

        self._restore_session()

    # ------------------------------------------------------------------
    # Qt properties

    def _get_state(self):
        return self._visible_state

    def _get_player(self):
        return self._visible_player

    def _get_list(self, key: str):
        value = self._state.get(key)
        return value if value is not None else []

    def _get_recent_albums(self): return self._get_list("recentAlbums")
    def _get_albums(self): return self._get_list("albums")
    def _get_artists(self): return self._get_list("artists")
    def _get_songs(self): return self._get_list("songs")
    def _get_album_tracks(self): return self._get_list("albumTracks")
    def _get_artist_albums(self): return self._get_list("artistAlbums")
    def _get_artist_songs(self): return self._get_list("artistSongs")
    def _get_search_albums(self): return self._get_list("searchAlbums")
    def _get_search_artists(self): return self._get_list("searchArtists")
    def _get_search_songs(self): return self._get_list("searchSongs")
    def _get_up_next(self): return self._up_next

    def _get_position(self) -> float:
        return self._position

    def _get_lyric_index(self) -> int:
        return self._lyric_index

    def _get_toast(self) -> str:
        return self._toast

    state = Property("QVariantMap", _get_state, notify=stateChanged)
    player = Property("QVariantMap", _get_player, notify=playerChanged)
    recentAlbums = Property("QVariantList", _get_recent_albums, notify=recentAlbumsChanged)
    albums = Property("QVariantList", _get_albums, notify=albumsChanged)
    artists = Property("QVariantList", _get_artists, notify=artistsChanged)
    songs = Property("QVariantList", _get_songs, notify=songsChanged)
    albumTracks = Property("QVariantList", _get_album_tracks, notify=albumTracksChanged)
    artistAlbums = Property("QVariantList", _get_artist_albums, notify=artistAlbumsChanged)
    artistSongs = Property("QVariantList", _get_artist_songs, notify=artistSongsChanged)
    searchAlbums = Property("QVariantList", _get_search_albums, notify=searchAlbumsChanged)
    searchArtists = Property("QVariantList", _get_search_artists, notify=searchArtistsChanged)
    searchSongs = Property("QVariantList", _get_search_songs, notify=searchSongsChanged)
    upNext = Property("QVariantList", _get_up_next, notify=upNextChanged)
    position = Property(float, _get_position, notify=positionChanged)
    lyricIndex = Property(int, _get_lyric_index, notify=lyricIndexChanged)
    toast = Property(str, _get_toast, notify=toastChanged)

    # ------------------------------------------------------------------
    # Config / session

    def _read_config(self) -> dict:
        try:
            return json.loads(self._config_path.read_text(encoding="utf-8"))
        except (OSError, ValueError):
            return {}

    def _write_config(self) -> None:
        payload = {
            "deviceId": self._device_id,
            "session": self._session.to_dict() if self._session else None,
            "libraryId": self._state.get("libraryId") or self._config.get("libraryId") or "",
        }
        try:
            temp = self._config_path.with_suffix(".tmp")
            temp.write_text(json.dumps(payload, indent=2), encoding="utf-8")
            os.chmod(temp, 0o600)
            temp.replace(self._config_path)
            self._config = payload
        except OSError:
            pass

    def _apply_session_state(self) -> None:
        if not self._session:
            return
        self._state.update({
            "loggedIn": True,
            "userName": self._session.user_name,
            "serverName": self._session.server_name or self._session.server_url,
            "serverURL": self._session.server_url,
            "loginError": "",
        })

    def _restore_session(self) -> None:
        saved = self._config.get("session")
        if isinstance(saved, dict):
            try:
                session = Session.from_dict(saved)
                if session.access_token and session.user_id:
                    self._session = session
                    self._client = JellyfinClient(session.server_url, session.access_token, session.device_id)
                    self._apply_session_state()
                    QTimer.singleShot(0, self._load_libraries)
            except (KeyError, TypeError, ValueError):
                pass
        if not self._session:
            env_server = os.environ.get("METEORA_SERVER")
            env_user = os.environ.get("METEORA_USER")
            env_pass = os.environ.get("METEORA_PASS")
            if env_server and env_user and env_pass:
                QTimer.singleShot(0, lambda: self.login(env_server, env_user, env_pass))

    def _expire_session(self, message: str = "Your session has expired. Sign in again.") -> None:
        self._session = None
        self._client = None
        self._songs_generation += 1
        self._catalog_generation += 1
        self._queue = []
        self._index = -1
        self._player = _new_player()
        self._publish_player()
        self._state.update({
            "loggedIn": False,
            "loginBusy": False,
            "loginError": message,
            "loading": False,
        })
        self._write_config()
        self._publish_state()

    # ------------------------------------------------------------------
    # Thread -> Qt main-thread dispatch

    def _run(self, work, on_ok, on_error=None) -> None:
        def worker() -> None:
            try:
                value = work()
            except Exception as error:  # noqa: BLE001 - delivered to the UI
                self._results.put(lambda error=error: self._async_error(error, on_error))
                return
            self._results.put(lambda value=value: on_ok(value))

        threading.Thread(target=worker, daemon=True).start()

    def _async_error(self, error: Exception, handler) -> None:
        if handler is not None:
            try:
                handler(error)
                return
            except Exception:  # noqa: BLE001
                traceback.print_exc()
                return
        print(f"[meteora] async error: {error}", flush=True)

    def _drain_results(self) -> None:
        for _ in range(50):
            try:
                callback = self._results.get_nowait()
            except queue.Empty:
                break
            try:
                callback()
            except Exception:  # noqa: BLE001
                traceback.print_exc()

    def _publish_state(self) -> None:
        self._state = dict(self._state)
        visible = {key: value for key, value in self._state.items()
                   if key not in self._state_list_keys}
        # Scalar counts let labels update without converting whole item lists.
        for key in self._state_list_keys:
            visible[key + "Count"] = len(self._state.get(key) or [])
        self._visible_state = visible
        for key, signal in self._list_signals.items():
            value = self._state.get(key)
            if value is None:
                value = []
            if value is not self._published_lists.get(key):
                self._published_lists[key] = value
                signal.emit()
        self.stateChanged.emit()

    def _publish_player(self) -> None:
        current = self._current()
        self._player["current"] = current
        self._player["index"] = self._index
        self._player["queueLength"] = len(self._queue)
        signature = (id(self._queue), self._index)
        if signature != self._up_next_signature:
            self._up_next_signature = signature
            up_next: list[dict] = []
            if self._index >= 0:
                for index in range(self._index + 1, len(self._queue)):
                    item = dict(self._queue[index])
                    item["queueIndex"] = index
                    up_next.append(item)
            self._up_next = up_next
            self.upNextChanged.emit()
        self._player = dict(self._player)
        self._visible_player = {key: value for key, value in self._player.items()
                                if key != "upNext"}
        self.playerChanged.emit()

    # ------------------------------------------------------------------
    # Authentication

    @Slot(str, str, str)
    def login(self, server: str, username: str, password: str) -> None:
        if self._state.get("loginBusy"):
            return
        self._state["loginBusy"] = True
        self._state["loginError"] = ""
        self._publish_state()
        device_id = self._device_id

        def ok(session: Session) -> None:
            self._session = session
            self._client = JellyfinClient(session.server_url, session.access_token, session.device_id)
            self._apply_session_state()
            self._state["loginBusy"] = False
            self._write_config()
            self._publish_state()
            self._load_libraries()

        def failed(error: Exception) -> None:
            self._state["loginBusy"] = False
            self._state["loginError"] = _message(error)
            self._publish_state()

        self._run(
            lambda: JellyfinClient.authenticate(server, username, password, device_id),
            ok,
            failed,
        )

    @Slot()
    def logout(self) -> None:
        self._session = None
        self._client = None
        self._songs_generation += 1
        self._catalog_generation += 1
        self._album_generation += 1
        self._search_generation += 1
        self._media.stop()
        self._media.setSource(QUrl())
        self._queue = []
        self._index = -1
        self._queue = []
        self._player = _new_player()
        self._position = 0.0
        self._toast = ""
        self._state = _new_state()
        self._write_config()
        self.positionChanged.emit()
        self.toastChanged.emit()
        self._publish_player()
        self._publish_state()

    @Slot()
    def retry(self) -> None:
        if not self._client or not self._session:
            return
        if not self._state.get("libraries"):
            self._load_libraries()
        else:
            self._load_catalog()

    @Slot(str, int, result=str)
    def imageUrl(self, item_id: str, max_height: int = 620) -> str:
        if not self._client or not item_id:
            return ""
        return self._client.image_url(item_id, max_height) or ""

    # ------------------------------------------------------------------
    # Libraries and catalogue

    def _load_libraries(self) -> None:
        if not self._client or not self._session:
            return
        client = self._client
        uid = self._session.user_id
        self._state["loading"] = True
        self._state["loadingError"] = ""
        self._publish_state()

        def failed(error: Exception) -> None:
            if getattr(error, "status", None) in (401, 403):
                self._expire_session()
                return
            self._state["loading"] = False
            self._state["loadingError"] = _message(error)
            self._publish_state()

        self._run(lambda: client.libraries(uid), self._libraries_loaded, failed)

    def _libraries_loaded(self, libraries: list[dict]) -> None:
        if not self._session:
            return
        if not libraries:
            self._state["libraries"] = []
            self._state["loading"] = False
            self._state["loadingError"] = "This Jellyfin server has no music libraries."
            self._publish_state()
            return
        self._state["libraries"] = libraries
        wanted = self._config.get("libraryId") or self._state.get("libraryId")
        chosen = next((library["id"] for library in libraries if library["id"] == wanted), libraries[0]["id"])
        self._state["libraryId"] = chosen
        self._write_config()
        self._publish_state()
        self._load_catalog()

    def _load_catalog(self) -> None:
        if not self._client or not self._session:
            return
        client = self._client
        uid = self._session.user_id
        library_id = self._state.get("libraryId") or None
        self._catalog_generation += 1
        generation = self._catalog_generation
        self._state["loading"] = True
        self._state["loadingError"] = ""
        self._publish_state()

        def work():
            with ThreadPoolExecutor(max_workers=3) as pool:
                recent_f = pool.submit(client.recent_albums, uid, 12, library_id)
                albums_f = pool.submit(client.albums, uid, library_id)
                artists_f = pool.submit(client.artists, uid, library_id)
                return recent_f.result(), albums_f.result(), artists_f.result()

        def ok(result) -> None:
            if generation != self._catalog_generation or not self._session:
                return
            recent, albums, artists = result
            self._state.update({
                "recentAlbums": recent,
                "albums": albums,
                "artists": artists,
                "loading": False,
                "loadingError": "",
            })
            if self._state.get("page") == "artist":
                self._refresh_artist_arrays()
            self._publish_state()
            self._start_songs_load()

        def failed(error: Exception) -> None:
            if generation != self._catalog_generation:
                return
            if getattr(error, "status", None) in (401, 403):
                self._expire_session()
                return
            self._state["loading"] = False
            self._state["loadingError"] = _message(error)
            self._publish_state()

        self._run(work, ok, failed)

    def _start_songs_load(self) -> None:
        if not self._client or not self._session:
            return
        if self._state.get("songsLoading") or self._state.get("songsLoaded"):
            return
        self._songs_generation += 1
        generation = self._songs_generation
        client = self._client
        uid = self._session.user_id
        library_id = self._state.get("libraryId") or None
        self._state.update({
            "songs": [], "songsTotal": 0, "songsLoading": True,
            "songsLoaded": False, "songsError": "",
        })
        self._publish_state()

        def worker() -> None:
            start = 0
            try:
                while True:
                    items, total = client.songs_page(uid, library_id, start)
                    if generation != self._songs_generation:
                        return
                    self._results.put(
                        lambda items=items, start=start, total=total: self._songs_loaded(generation, items, start, total)
                    )
                    if not items:
                        break
                    start += len(items)
                    if total is not None and start >= total:
                        break
                    if total is None and len(items) < api.PAGE_SIZE:
                        break
            except Exception as error:  # noqa: BLE001
                self._results.put(lambda error=error: self._songs_failed(generation, error))
                return
            self._results.put(lambda: self._songs_done(generation))

        threading.Thread(target=worker, daemon=True).start()

    def _songs_loaded(self, generation: int, items: list[dict], start: int, total) -> None:
        if generation != self._songs_generation:
            return
        self._state["songs"] = list(self._state.get("songs") or []) + items
        if isinstance(total, int):
            self._state["songsTotal"] = total
        if self._state.get("page") == "artist":
            self._refresh_artist_arrays()
        self._publish_state()

    def _songs_done(self, generation: int) -> None:
        if generation != self._songs_generation:
            return
        self._state["songsLoading"] = False
        self._state["songsLoaded"] = True
        self._state["songsTotal"] = max(self._state.get("songsTotal", 0), len(self._state.get("songs") or []))
        self._publish_state()

    def _songs_failed(self, generation: int, error: Exception) -> None:
        if generation != self._songs_generation:
            return
        self._state["songsLoading"] = False
        self._state["songsLoaded"] = False
        self._state["songsError"] = _message(error)
        self._publish_state()

    @Slot()
    def retrySongs(self) -> None:
        if self._state.get("songsLoading") or self._state.get("songsLoaded"):
            return
        self._start_songs_load()

    # ------------------------------------------------------------------
    # Navigation and library selection

    @Slot(str)
    def selectLibrary(self, library_id: str) -> None:
        if not library_id or library_id == self._state.get("libraryId"):
            return
        self._state["libraryId"] = library_id
        self._songs_generation += 1
        self._state.update({
            "recentAlbums": [], "albums": [], "artists": [], "songs": [],
            "songsLoading": False, "songsLoaded": False, "songsTotal": 0, "songsError": "",
            "page": "home", "album": {}, "albumTracks": [], "albumTracksLoading": False,
            "albumTracksError": "", "artist": {}, "artistAlbums": [], "artistSongs": [],
        })
        self._write_config()
        self._publish_state()
        self._load_catalog()

    @Slot(str)
    def go(self, page: str) -> None:
        if page not in ("home", "albums", "artists", "songs", "search", "downloads"):
            return
        self._state["page"] = page
        if page == "songs" and not self._state.get("songsLoaded") and not self._state.get("songsLoading"):
            self._start_songs_load()
        self._publish_state()

    @Slot()
    def back(self) -> None:
        page = self._state.get("page")
        if page in ("album", "artist"):
            self._state["page"] = self._detail_back or "home"
        else:
            self._state["page"] = "home"
        self._publish_state()

    def _find_album(self, album_id: str) -> dict | None:
        for key in ("albums", "recentAlbums", "searchAlbums"):
            for album in self._state.get(key) or []:
                if album.get("id") == album_id:
                    return album
        return None

    def _find_artist(self, artist_id: str) -> dict | None:
        for key in ("artists", "searchArtists"):
            for artist in self._state.get(key) or []:
                if artist.get("id") == artist_id:
                    return artist
        return None

    def _find_track(self, track_id: str) -> dict | None:
        sources = [
            self._state.get("albumTracks") or [],
            self._state.get("searchSongs") or [],
            self._state.get("artistSongs") or [],
        ]
        if self._queue:
            sources.append(self._queue)
        for source in sources:
            for item in source:
                if item.get("id") == track_id and not item.get("isAlbum"):
                    return item
        for item in self._state.get("songs") or []:
            if item.get("id") == track_id:
                return item
        return None

    @Slot(str)
    def openAlbum(self, album_id: str) -> None:
        album = self._find_album(album_id) or {}
        if not album and self._state.get("album", {}).get("id") == album_id:
            album = self._state["album"]
        if not album:
            return
        page = self._state.get("page")
        if page in ("home", "albums", "artists", "songs", "search", "artist", "downloads"):
            self._detail_back = page
        else:
            self._detail_back = "albums"
        self._album_generation += 1
        generation = self._album_generation
        self._state.update({
            "page": "album", "album": album, "albumTracks": [],
            "albumTracksLoading": True, "albumTracksError": "",
        })
        self._publish_state()

        cached = self._tracks_cache.get(album_id)
        if cached is not None:
            self._album_generation += 1
            generation = self._album_generation
            self._state.update({
                "albumTracks": cached, "albumTracksLoading": False, "albumTracksError": "",
            })
            self._publish_state()
            return

        if not self._client or not self._session:
            return
        client = self._client
        uid = self._session.user_id

        def ok(tracks: list[dict]) -> None:
            if generation != self._album_generation:
                return
            self._tracks_cache[album_id] = tracks
            self._state["albumTracks"] = tracks
            self._state["albumTracksLoading"] = False
            self._state["albumTracksError"] = ""
            self._publish_state()

        def failed(error: Exception) -> None:
            if generation != self._album_generation:
                return
            self._state["albumTracksLoading"] = False
            self._state["albumTracksError"] = _message(error)
            self._publish_state()

        self._run(lambda: client.tracks(album_id, uid), ok, failed)

    @Slot(str)
    def openArtist(self, artist_id: str) -> None:
        artist = self._find_artist(artist_id)
        if not artist:
            return
        page = self._state.get("page")
        if page in ("home", "albums", "artists", "songs", "search", "album"):
            self._detail_back = page
        else:
            self._detail_back = "artists"
        self._state["artist"] = artist
        self._state["page"] = "artist"
        self._refresh_artist_arrays()
        self._publish_state()
        if not self._state.get("songsLoaded") and not self._state.get("songsLoading"):
            self._start_songs_load()

    def _refresh_artist_arrays(self) -> None:
        artist = self._state.get("artist") or {}
        name = str(artist.get("name") or "").strip().casefold()
        if not name:
            return

        def matches(item: dict) -> bool:
            if str(item.get("artistLine") or "").strip().casefold() == name:
                return True
            return any(str(value).strip().casefold() == name for value in item.get("artists") or [])

        self._state["artistAlbums"] = [a for a in self._state.get("albums") or [] if matches(a)]
        self._state["artistSongs"] = [song for song in self._state.get("songs") or [] if matches(song)]

    @Slot(str)
    def search(self, term: str) -> None:
        cleaned = (term or "").strip()
        self._search_generation += 1
        generation = self._search_generation
        self._state["searchTerm"] = cleaned
        if not cleaned:
            self._state.update({
                "searchAlbums": [], "searchArtists": [], "searchSongs": [],
                "searchBusy": False, "searchError": "",
            })
            self._publish_state()
            return
        if not self._client or not self._session:
            return
        self._state.update({"searchBusy": True, "searchError": ""})
        self._publish_state()
        client = self._client
        uid = self._session.user_id

        def ok(result: dict) -> None:
            if generation != self._search_generation:
                return
            self._state.update({
                "searchAlbums": result.get("albums") or [],
                "searchArtists": result.get("artists") or [],
                "searchSongs": result.get("songs") or [],
                "searchBusy": False,
                "searchError": "",
            })
            self._publish_state()

        def failed(error: Exception) -> None:
            if generation != self._search_generation:
                return
            self._state["searchBusy"] = False
            self._state["searchError"] = _message(error)
            self._publish_state()

        self._run(lambda: client.search(cleaned, uid), ok, failed)

    # ------------------------------------------------------------------
    # Player: queue and transport

    def _current(self) -> dict | None:
        if 0 <= self._index < len(self._queue):
            return self._queue[self._index]
        return None

    @Slot(str, int)
    def playFromList(self, list_name: str, index: int) -> None:
        if list_name == "album":
            items = self._state.get("albumTracks") or []
        elif list_name == "songs":
            items = self._state.get("songs") or []
        elif list_name == "search":
            items = self._state.get("searchSongs") or []
        elif list_name == "artist":
            items = self._state.get("artistSongs") or []
        else:
            return
        if not items:
            return
        self.play_from(items, max(0, min(int(index), len(items) - 1)))

    def play_from(self, items: list[dict], start_index: int = 0) -> None:
        if not items:
            return
        self._queue = list(items)
        self._index = max(0, min(start_index, len(self._queue) - 1))
        self._start_current()

    @Slot(bool)
    def playAlbum(self, shuffle: bool) -> None:
        items = list(self._state.get("albumTracks") or [])
        if not items:
            return
        if shuffle:
            random.shuffle(items)
        self.play_from(items, 0)

    @Slot()
    def togglePlayPause(self) -> None:
        if self._current() is None:
            return
        if self._media.playbackState() == QMediaPlayer.PlayingState:
            self._media.pause()
        else:
            if self._media.mediaStatus() == QMediaPlayer.EndOfMedia:
                self._media.setPosition(0)
            self._media.play()

    @Slot()
    def nextTrack(self) -> None:
        if self._index + 1 < len(self._queue):
            self._index += 1
            self._start_current()

    @Slot()
    def previousTrack(self) -> None:
        if self._index > 0:
            self._index -= 1
            self._start_current()
        elif self._current() is not None:
            self.seek(0.0)

    @Slot(float)
    def seek(self, seconds: float) -> None:
        if self._current() is None:
            return
        limit = max(0.0, float(self._player.get("duration") or 0.0))
        value = max(0.0, min(float(seconds), limit if limit > 0 else float(seconds)))
        self._media.setPosition(int(value * 1000))
        self._position = value
        self._media_set_position_feedback = getattr(self, "_media_set_position_feedback", 0) + 1
        self.positionChanged.emit()
        self._update_lyric_index()

    @Slot(int)
    def setVolume(self, volume: int) -> None:
        value = max(0, min(100, int(volume)))
        self._audio.setVolume(value / 100.0)
        self._player["volume"] = value
        self._publish_player()

    def _start_current(self) -> None:
        item = self._current()
        if item is None or not self._client:
            return
        self._media.stop()
        self._player["error"] = ""
        self._player["duration"] = float(item.get("duration") or 0.0)
        self._player["lyrics"] = dict(EMPTY_LYRICS)
        self._player["lyricsState"] = "idle"
        self._lyric_index = -1
        self.lyricIndexChanged.emit()
        self._position = 0.0
        self.positionChanged.emit()
        self._player["isBuffering"] = True

        url = self._client.stream_url(item)
        self._media.setSource(QUrl(url))
        self._media.play()
        self._publish_player()
        if self._player.get("panel") == "lyrics":
            self._load_lyrics(item["id"])
        if (item.get("stats") or {}).get("isEmpty"):
            self._ensure_detail(item["id"])

    @Slot()
    def retryCurrent(self) -> None:
        if self._current() is not None:
            self._start_current()

    @Slot()
    def openNowPlaying(self) -> None:
        if self._current() is None:
            return
        if not self._player.get("nowPlaying"):
            self._player["panel"] = ""
        self._player["nowPlaying"] = True
        self._publish_player()

    @Slot()
    def closeNowPlaying(self) -> None:
        self._player["nowPlaying"] = False
        self._player["panel"] = ""
        self._publish_player()

    @Slot(str)
    def togglePanel(self, panel: str) -> None:
        if panel not in ("lyrics", "queue") or self._current() is None:
            return
        self._player["panel"] = "" if self._player.get("panel") == panel else panel
        self._publish_player()
        if self._player["panel"] == "lyrics":
            self._load_lyrics(self._current()["id"])

    @Slot(int)
    def jumpToQueueIndex(self, target: int) -> None:
        if 0 <= target < len(self._queue) and target != self._index:
            self._index = target
            self._start_current()

    @Slot(str, str)
    def queueSong(self, song_id: str, placement: str) -> None:
        item = self._find_track(song_id)
        if item is None:
            self.showToast("Couldn't find that song")
            return
        self._queue_items([item], placement)

    @Slot(str, str)
    def queueAlbum(self, album_id: str, placement: str) -> None:
        cached = self._tracks_cache.get(album_id)
        if cached is not None:
            self._queue_items(cached, placement)
            return
        if not self._client or not self._session:
            return
        client = self._client
        uid = self._session.user_id

        def ok(tracks: list[dict]) -> None:
            if not tracks:
                self.showToast("Couldn't load album tracks")
                return
            self._tracks_cache[album_id] = tracks
            self._queue_items(tracks, placement)

        def failed(_error: Exception) -> None:
            self.showToast("Couldn't load album tracks")

        self._run(lambda: client.tracks(album_id, uid), ok, failed)

    def _queue_items(self, items: list[dict], placement: str) -> None:
        if not items or placement not in ("next", "after_album", "queue"):
            return
        was_idle = self._current() is None
        if was_idle:
            self.play_from(items, 0)
            confirmation = "Playing now" if placement in ("next", "after_album") else "Added — playing now"
        elif placement == "next":
            insert = self._index + 1
            self._queue = self._queue[:insert] + list(items) + self._queue[insert:]
            self._publish_player()
            confirmation = "Playing next"
        elif placement == "queue":
            self._queue = self._queue + list(items)
            self._publish_player()
            if len(items) == 1:
                confirmation = "Added to queue"
            else:
                confirmation = f"Added {len(items)} tracks to queue"
        else:
            playing = self._current() or {}
            insert = self._index + 1
            playing_id = playing.get("albumId") or ""
            playing_album = playing.get("album") or ""
            while insert < len(self._queue):
                candidate = self._queue[insert]
                if playing_id:
                    same = candidate.get("albumId") == playing_id
                elif playing_album:
                    same = candidate.get("album") == playing_album
                else:
                    same = False
                if not same:
                    break
                insert += 1
            self._queue = self._queue[:insert] + list(items) + self._queue[insert:]
            self._publish_player()
            confirmation = "Playing after this album"
        self.showToast(confirmation)

    # ------------------------------------------------------------------
    # Lyrics

    def _load_lyrics(self, track_id: str) -> None:
        cached = self._lyrics_cache.get(track_id)
        if cached is not None:
            self._show_lyrics_doc(track_id, cached)
            return
        if not self._client or self._lyrics_loading_id == track_id:
            return
        client = self._client
        self._lyrics_loading_id = track_id
        self._player["lyrics"] = dict(EMPTY_LYRICS)
        self._player["lyricsState"] = "loading"
        self._lyric_index = -1
        self.lyricIndexChanged.emit()
        self._publish_player()

        def ok(document) -> None:
            if self._lyrics_loading_id == track_id:
                self._lyrics_loading_id = None
            self._lyrics_cache[track_id] = document or dict(EMPTY_LYRICS)
            if self._current() and self._current().get("id") == track_id:
                self._show_lyrics_doc(track_id, document or dict(EMPTY_LYRICS))

        def failed(_error: Exception) -> None:
            if self._lyrics_loading_id == track_id:
                self._lyrics_loading_id = None
            current = self._current()
            if current and current.get("id") == track_id:
                self._player["lyricsState"] = "failed"
                self._publish_player()

        self._run(lambda: client.lyrics(track_id), ok, failed)

    def _show_lyrics_doc(self, track_id: str, document: dict) -> None:
        current = self._current()
        if not current or current.get("id") != track_id:
            return
        self._player["lyrics"] = document
        self._player["lyricsState"] = "notfound" if document.get("empty", not document.get("lines")) else "loaded"
        self._lyric_index = -1
        self.lyricIndexChanged.emit()
        self._publish_player()
        self._update_lyric_index()

    def _update_lyric_index(self) -> None:
        state = self._player.get("lyricsState")
        if state != "loaded":
            index = -1
        else:
            lines = (self._player.get("lyrics") or {}).get("lines") or []
            synced = bool((self._player.get("lyrics") or {}).get("synced"))
            if not synced or not lines:
                index = -1
            else:
                index = -1
                position = self._position + 0.15
                for idx, line in enumerate(lines):
                    if float(line.get("time") or 0) <= position:
                        index = idx
                    else:
                        break
        if index != self._lyric_index:
            self._lyric_index = index
            self.lyricIndexChanged.emit()

    # ------------------------------------------------------------------
    # Quality detail for lightweight Song rows

    def _ensure_detail(self, item_id: str) -> None:
        cached = self._detail_cache.get(item_id)
        if cached is not None:
            self._apply_detail(item_id, cached)
            return
        if item_id in self._detail_inflight or not self._client or not self._session:
            return
        self._detail_inflight.add(item_id)
        client = self._client
        uid = self._session.user_id

        def ok(detail) -> None:
            self._detail_inflight.discard(item_id)
            if detail:
                self._detail_cache[item_id] = detail
                self._apply_detail(item_id, detail)

        def failed(_error: Exception) -> None:
            self._detail_inflight.discard(item_id)

        self._run(lambda: client.item_details(item_id, uid), ok, failed)

    def _apply_detail(self, item_id: str, detail: dict) -> None:
        if not detail:
            return
        changed = False
        if 0 <= self._index < len(self._queue) and self._queue[self._index].get("id") == item_id:
            self._queue[self._index] = detail
            changed = True
            current = self._current()
            if current and current.get("id") == item_id:
                self._player["current"] = detail
        if changed:
            self._publish_player()

    # ------------------------------------------------------------------
    # Toasts

    @Slot(str)
    def showToast(self, message: str) -> None:
        if not message:
            return
        self._toast = message
        self._toast_timer.start()
        self.toastChanged.emit()

    def _clear_toast(self) -> None:
        self._toast = ""
        self.toastChanged.emit()

    # ------------------------------------------------------------------
    # QMediaPlayer signals

    def _on_position_changed(self, milliseconds: int) -> None:
        seconds = max(0.0, milliseconds / 1000.0)
        self._position = seconds
        self._update_lyric_index()
        now = __import__("time").monotonic()
        if now - self._last_position_emit >= 0.2:
            self._last_position_emit = now
            self.positionChanged.emit()

    def _on_duration_changed(self, milliseconds: int) -> None:
        seconds = max(0.0, milliseconds / 1000.0)
        if abs(seconds - float(self._player.get("duration") or 0.0)) > 0.15:
            self._player["duration"] = seconds
            self._publish_player()

    def _on_playback_state_changed(self, state) -> None:
        playing = state == QMediaPlayer.PlayingState
        if playing != self._player.get("isPlaying"):
            self._player["isPlaying"] = playing
            if playing:
                self._player["isBuffering"] = False
            self._publish_player()

    def _on_media_status_changed(self, status) -> None:
        buffering = status in (
            QMediaPlayer.LoadingMedia,
            QMediaPlayer.StalledMedia,
            QMediaPlayer.BufferingMedia,
        )
        if buffering != self._player.get("isBuffering"):
            self._player["isBuffering"] = buffering
            self._publish_player()
        if status == QMediaPlayer.EndOfMedia:
            if self._index + 1 < len(self._queue):
                self._index += 1
                self._start_current()
            else:
                self._player["isPlaying"] = False
                self._publish_player()

    def _on_media_error(self, *args) -> None:
        message = args[-1] if args and isinstance(args[-1], str) else ""
        if not message:
            message = "Couldn't play this track."
        self._player["error"] = message
        self._player["isBuffering"] = False
        self._publish_player()
