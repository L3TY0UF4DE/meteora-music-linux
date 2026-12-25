"""Jellyfin API client for Meteora Music for Linux.

This is a small standard-library-only client (urllib) so the Qt UI doesn't need
another runtime dependency. It mirrors the requests the macOS/iOS apps make and
returns flat, QML-friendly dictionaries for media items.
"""

from __future__ import annotations

import json
import urllib.error
import urllib.parse
import urllib.request
from concurrent.futures import ThreadPoolExecutor
from dataclasses import asdict, dataclass, field

APP_NAME = "Meteora Music"
APP_VERSION = "1.0"
DEVICE_NAME = "Linux"
PAGE_SIZE = 500


class JellyfinError(Exception):
    """A user-displayable Jellyfin error."""

    def __init__(self, message: str, status: int | None = None):
        super().__init__(message)
        self.message = message
        self.status = status


@dataclass
class Session:
    server_url: str
    access_token: str
    user_id: str
    user_name: str
    server_name: str
    device_id: str
    server_version: str = ""

    def to_dict(self) -> dict:
        return asdict(self)

    @classmethod
    def from_dict(cls, value: dict) -> "Session":
        def field(snake: str, camel: str, default: str = "") -> str:
            return value.get(snake, value.get(camel, default))

        return cls(
            server_url=field("server_url", "serverUrl"),
            access_token=field("access_token", "accessToken"),
            user_id=field("user_id", "userId"),
            user_name=field("user_name", "userName"),
            server_name=field("server_name", "serverName"),
            device_id=field("device_id", "deviceId"),
            server_version=field("server_version", "serverVersion"),
        )


def normalize_server_url(value: str) -> str:
    """Accept server addresses with or without a scheme; return a clean base URL."""
    raw = (value or "").strip()
    if not raw:
        raise JellyfinError("Enter your Jellyfin server address.")
    if "://" not in raw:
        raw = "https://" + raw
    parts = urllib.parse.urlsplit(raw)
    if parts.scheme not in ("http", "https") or not parts.netloc:
        raise JellyfinError("That doesn't look like a valid server address.")
    return raw.rstrip("/")


def normalize_text(value) -> str:
    return "" if value is None else str(value)


def preferred_container(raw: str | None) -> str | None:
    """Pick an audio container from Jellyfin's sometimes comma-separated list."""
    if not raw:
        return None
    formats = {
        "mp3", "flac", "m4a", "aac", "ogg", "oga", "opus", "wav",
        "alac", "wma", "aiff", "aif", "ape", "wv", "dsf", "webm",
    }
    tokens = [
        token.strip().lower()
        for token in str(raw).split(",")
        if token.strip() and token.strip().lower() != "unknown"
    ]
    if not tokens:
        return None
    return next((token for token in tokens if token in formats), tokens[0])


def _trim_zeros(value: str) -> str:
    while "." in value and (value.endswith("0") or value.endswith(".")):
        value = value[:-1]
    return value


def _number(value: float, fraction_digits: int) -> str:
    if value.is_integer():
        return f"{int(value):,}"
    text = f"{value:,.{fraction_digits}f}"
    return _trim_zeros(text)


def stats_for(raw: dict) -> dict:
    """Quality facts and display strings from a Jellyfin item."""
    duration = (raw.get("RunTimeTicks") or 0) / 10_000_000
    sources = raw.get("MediaSources") or []
    source = sources[0] if sources and isinstance(sources[0], dict) else {}
    streams = source.get("MediaStreams") or []
    stream = next(
        (
            item for item in streams
            if isinstance(item, dict)
            and str(item.get("Type") or "").lower() == "audio"
        ),
        {},
    ) or {}

    codec = stream.get("Codec") or raw.get("Container") or source.get("Container")
    bitrate = stream.get("BitRate") or source.get("BitRate")
    sample_rate = stream.get("SampleRate")
    bit_depth = stream.get("BitDepth")
    channels = stream.get("Channels")
    container = source.get("Container") or raw.get("Container")

    if not bitrate and source.get("Size") and duration > 0:
        bitrate = int(float(source["Size"]) * 8 / duration)

    codec_text = str(codec).upper() if codec else None
    bitrate_text = None
    if bitrate and bitrate > 0:
        kbps = bitrate / 1000
        bitrate_text = (
            f"{_number(kbps, 1)} kbps" if kbps < 100 else f"{_number(kbps, 0)} kbps"
        )
    sample_text = None
    if sample_rate and sample_rate > 0:
        sample_text = f"{_trim_zeros(_number(sample_rate / 1000, 2))} kHz"
    depth_text = f"{bit_depth}-bit" if bit_depth and bit_depth > 0 else None
    channel_text = None
    if channels and channels > 0:
        channel_text = "Mono" if channels == 1 else "Stereo" if channels == 2 else f"{channels} channels"

    headline_parts = [part for part in (codec_text, sample_text) if part]
    detail_parts = [part for part in (depth_text, bitrate_text, channel_text) if part]
    summary_parts = [part for part in (codec_text, depth_text, sample_text, channel_text, bitrate_text) if part]

    return {
        "codec": codec_text,
        "bitrate": bitrate_text,
        "sampleRate": sample_text,
        "bitDepth": depth_text,
        "channels": channel_text,
        "headline": " · ".join(headline_parts) if headline_parts else "Audio quality unavailable",
        "detail": " · ".join(detail_parts) if detail_parts else "No stream details from the server",
        "summary": " · ".join(summary_parts),
        "container": preferred_container(container),
        "isEmpty": not any((bitrate, sample_rate, codec)),
    }


def letter_for(name: str) -> str:
    import unicodedata

    text = unicodedata.normalize("NFKD", name or "").lstrip()
    text = "".join(ch for ch in text if not unicodedata.combining(ch))
    if not text:
        return "#"
    first = text[0].upper()
    return first if "A" <= first <= "Z" else "#"


def normalize_item(raw: dict) -> dict:
    """Flatten a Jellyfin MediaItem into a compact dict used by QML."""
    if not isinstance(raw, dict):
        return {}

    name = normalize_text(raw.get("Name")).strip() or "Untitled"
    item_type = normalize_text(raw.get("Type"))
    is_album = item_type.lower() == "musicalbum"
    album = normalize_text(raw.get("Album")) or None
    album_id = raw.get("AlbumId") or None
    album_artist = normalize_text(raw.get("AlbumArtist")) or None
    artists_raw = raw.get("Artists") or []
    artists = [str(a) for a in artists_raw if a] if isinstance(artists_raw, list) else []
    artist_line = album_artist or (artists[0] if artists else None)

    image_tags = raw.get("ImageTags") or {}
    has_primary = "Primary" in image_tags or "primary" in image_tags
    artwork_id = raw.get("Id") if has_primary else (album_id or raw.get("Id"))

    duration = (raw.get("RunTimeTicks") or 0) / 10_000_000
    stats = stats_for(raw)

    # Useful "Artist — Album" line for song subtitles.
    subtitle_bits = [value for value in (artist_line, album) if value]
    artist_album_line = " — ".join(subtitle_bits) if subtitle_bits else None

    result = {
        "id": str(raw.get("Id") or ""),
        "name": name,
        "type": item_type,
        "isAlbum": is_album,
        "artists": artists,
        "albumArtist": album_artist,
        "artistLine": artist_line,
        "artistAlbumLine": artist_album_line,
        "album": album,
        "albumId": album_id,
        "productionYear": raw.get("ProductionYear"),
        "duration": round(duration, 3),
        "durationLabel": format_time(duration),
        "artworkId": artwork_id or raw.get("Id"),
        "indexNumber": raw.get("IndexNumber"),
        "sortLetter": letter_for(name),
        "stats": stats,
    }
    if is_album:
        result["subtitle"] = artist_line or "Unknown artist"
    else:
        result["subtitle"] = album or artist_line or "Unknown artist"
    return result


def format_time(seconds: float) -> str:
    try:
        total = max(0, int(round(float(seconds))))
    except (TypeError, ValueError):
        total = 0
    hours, rem = divmod(total, 3600)
    minutes, secs = divmod(rem, 60)
    if hours:
        return f"{hours}:{minutes:02d}:{secs:02d}"
    return f"{minutes}:{secs:02d}"


def parse_lyrics(response: dict | None) -> dict:
    """Parse Jellyfin's /Audio/{id}/Lyrics response into a QML-friendly doc."""
    raw_lines = (response or {}).get("Lyrics") or []
    cleaned = []
    for line in raw_lines:
        if not isinstance(line, dict):
            continue
        text = normalize_text(line.get("Text")).strip()
        if not text:
            continue
        cleaned.append({"text": text, "start": line.get("Start")})
    if not cleaned:
        return {"lines": [], "synced": False, "empty": True, "attribution": "Lyrics from Jellyfin"}

    synced = all(line["start"] is not None for line in cleaned)
    if synced:
        sorted_lines = sorted(
            enumerate(cleaned),
            key=lambda pair: (pair[1]["start"] or 0, pair[0]),
        )
        lines = [
            {"time": max(0.0, float(entry["start"] or 0) / 10_000_000), "text": entry["text"]}
            for _, entry in sorted_lines
        ]
    else:
        lines = [{"time": 0.0, "text": entry["text"]} for entry in cleaned]

    return {
        "lines": lines,
        "synced": synced,
        "empty": False,
        "attribution": "Lyrics from Jellyfin",
    }


class JellyfinClient:
    def __init__(self, server_url: str, token: str | None, device_id: str):
        self.base_url = server_url.rstrip("/") + "/"
        self.token = token
        self.device_id = device_id
        self._opener = urllib.request.build_opener()

    # ---- transport -----------------------------------------------------

    def authorization_header(self) -> str:
        fields = [
            f'Client="{APP_NAME}"',
            f'Device="{DEVICE_NAME}"',
            f'DeviceId="{self.device_id}"',
            f'Version="{APP_VERSION}"',
        ]
        if self.token:
            fields.append(f'Token="{self.token}"')
        return "MediaBrowser " + ", ".join(fields)

    def _headers(self, json_body: bool = False) -> dict[str, str]:
        headers = {"Authorization": self.authorization_header()}
        if json_body:
            headers["Content-Type"] = "application/json"
        return headers

    def _url(self, path: str, query: dict | None = None) -> str:
        url = urllib.parse.urljoin(self.base_url, urllib.parse.quote(path.lstrip("/"), safe="/%"))
        if query:
            pairs = [(key, str(value)) for key, value in query.items() if value is not None]
            url += ("&" if "?" in url else "?") + urllib.parse.urlencode(pairs)
        return url

    def _request(self, method: str, path: str, query: dict | None = None, body: dict | None = None):
        data = None
        headers = self._headers(json_body=body is not None)
        if body is not None:
            data = json.dumps(body).encode("utf-8")
        request = urllib.request.Request(
            self._url(path, query), data=data, headers=headers, method=method
        )
        try:
            with self._opener.open(request, timeout=20) as response:
                raw = response.read()
        except urllib.error.HTTPError as error:
            status = error.code
            detail = ""
            try:
                detail = error.read().decode("utf-8", "replace")
            except Exception:
                pass
            if status in (400, 401):
                message = "Your session has expired. Sign in again." if self.token else "Wrong username or password."
            elif status == 404:
                message = "Not found on this Jellyfin server."
            elif status == 503:
                message = "The Jellyfin server is busy or unavailable."
            else:
                message = (detail or f"The server responded with status {status}.")[:300]
            raise JellyfinError(message, status=status)
        except urllib.error.URLError:
            raise JellyfinError("Couldn't reach the server. Check the address and your network.")
        except TimeoutError:
            raise JellyfinError("The server took too long to respond. Check your connection.")
        except OSError:
            raise JellyfinError("Couldn't reach the server. Check the address and your network.")
        if not raw:
            return None
        try:
            return json.loads(raw.decode("utf-8"))
        except (UnicodeDecodeError, json.JSONDecodeError) as error:
            raise JellyfinError("The server sent a response Meteora Music didn't understand.") from error

    def _get(self, path: str, query: dict | None = None):
        return self._request("GET", path, query=query)

    def _post(self, path: str, body: dict | None = None):
        return self._request("POST", path, body=body or {})

    # ---- authentication -------------------------------------------------

    @classmethod
    def authenticate(cls, server_url: str, username: str, password: str, device_id: str) -> Session:
        server_url = normalize_server_url(server_url)
        client = cls(server_url, None, device_id)
        response = client._post("Users/AuthenticateByName", {
            "Username": username,
            "Pw": password,
        })
        if not isinstance(response, dict) or not response.get("AccessToken"):
            raise JellyfinError("Wrong username or password.")
        user = response.get("User") or {}
        server_name = urllib.parse.urlsplit(server_url).hostname or "Jellyfin"
        server_version = ""
        try:
            info = client.server_info() or {}
            server_name = info.get("ServerName") or server_name
            server_version = info.get("Version") or ""
        except JellyfinError:
            pass
        return Session(
            server_url=server_url,
            access_token=str(response["AccessToken"]),
            user_id=str(user.get("Id") or ""),
            user_name=str(user.get("Name") or username),
            server_name=server_name,
            device_id=device_id,
            server_version=server_version,
        )

    def server_info(self) -> dict:
        return self._get("System/Info/Public") or {}

    # ---- library queries -----------------------------------------------

    def libraries(self, user_id: str) -> list[dict]:
        data = self._get(f"Users/{user_id}/Views") or {}
        items = data.get("Items") or []
        music = [
            {"id": item.get("Id"), "name": item.get("Name") or "Music"}
            for item in items
            if str(item.get("CollectionType") or "").lower() == "music"
        ]
        if not music and items:
            music = [{"id": item.get("Id"), "name": item.get("Name") or "Music"} for item in items]
        return music

    def _query_items(self, query: dict) -> dict:
        return self._get("Items", query) or {}

    def all_items(self, user_id: str, item_type: str, sort_by: str,
                  fields: str | None = None, library_id: str | None = None) -> list[dict]:
        base_query = {
            "userId": user_id,
            "IncludeItemTypes": item_type,
            "Recursive": "true",
            "SortBy": sort_by,
            "SortOrder": "Ascending",
            "ImageTypeLimit": "1",
            "EnableImageTypes": "Primary",
            "Limit": PAGE_SIZE,
        }
        if fields:
            base_query["Fields"] = fields
        if library_id:
            base_query["ParentId"] = library_id

        first = self._query_items({**base_query, "StartIndex": 0})
        raw_items = list(first.get("Items") or [])
        total = first.get("TotalRecordCount")
        if isinstance(total, int) and total > len(raw_items) and raw_items:
            starts = list(range(len(raw_items), total, PAGE_SIZE))
            # Fetch a few pages at a time instead of one HTTP round-trip each.
            with ThreadPoolExecutor(max_workers=4) as pool:
                pages = list(pool.map(
                    lambda start: self._query_items({**base_query, "StartIndex": start}),
                    starts,
                ))
            for page in pages:
                raw_items.extend(page.get("Items") or [])
        elif not isinstance(total, int):
            # Server omitted the count. Fall back to sequential paging.
            while raw_items and len(raw_items) % PAGE_SIZE == 0:
                page = self._query_items({**base_query, "StartIndex": len(raw_items)})
                page_items = page.get("Items") or []
                if not page_items:
                    break
                raw_items.extend(page_items)
                if len(page_items) < PAGE_SIZE:
                    break
        return [normalize_item(item) for item in raw_items]

    def albums(self, user_id: str, library_id: str | None = None) -> list[dict]:
        return self.all_items(user_id, "MusicAlbum", "SortName",
                              fields="ProductionYear,AlbumArtist", library_id=library_id)

    def recent_albums(self, user_id: str, limit: int = 12,
                      library_id: str | None = None) -> list[dict]:
        query = {
            "userId": user_id,
            "IncludeItemTypes": "MusicAlbum",
            "Recursive": "true",
            "SortBy": "DateCreated,SortName",
            "SortOrder": "Descending",
            "Fields": "ProductionYear,AlbumArtist",
            "ImageTypeLimit": "1",
            "EnableImageTypes": "Primary",
            "Limit": limit,
        }
        if library_id:
            query["ParentId"] = library_id
        result = self._query_items(query)
        return [normalize_item(item) for item in result.get("Items") or []]

    def artists(self, user_id: str, library_id: str | None = None) -> list[dict]:
        return self.all_items(user_id, "MusicArtist", "SortName", library_id=library_id)

    def songs(self, user_id: str, library_id: str | None = None) -> list[dict]:
        return self.all_items(
            user_id, "Audio", "SortName",
            fields="MediaSources,MediaStreams,AlbumArtist,ProductionYear",
            library_id=library_id,
        )

    def songs_page(self, user_id: str, library_id: str | None, start: int,
                   limit: int = PAGE_SIZE, detailed: bool = False) -> tuple[list[dict], int | None]:
        """One lightweight page of songs for the large library list.

        Audio-quality fields are fetched for the current track only, so the
        initial Songs list can appear much sooner on slow hardware/connections.
        """
        query = {
            "userId": user_id,
            "IncludeItemTypes": "Audio",
            "Recursive": "true",
            "SortBy": "SortName",
            "SortOrder": "Ascending",
            "ImageTypeLimit": "1",
            "EnableImageTypes": "Primary",
            "StartIndex": start,
            "Limit": limit,
            "Fields": "MediaSources,AlbumArtist,ProductionYear" if detailed else "AlbumArtist,ProductionYear",
        }
        if library_id:
            query["ParentId"] = library_id
        result = self._query_items(query)
        items = [normalize_item(raw) for raw in result.get("Items") or []]
        total = result.get("TotalRecordCount")
        return items, total if isinstance(total, int) else None

    def item_details(self, item_id: str, user_id: str) -> dict | None:
        query = {
            "userId": user_id,
            "Ids": item_id,
            "Recursive": "true",
            "Fields": "MediaSources,MediaStreams,AlbumArtist,ProductionYear",
            "ImageTypeLimit": "1",
            "EnableImageTypes": "Primary",
            "Limit": 1,
        }
        result = self._query_items(query)
        raw_items = result.get("Items") or []
        if not raw_items:
            return None
        return normalize_item(raw_items[0])

    def tracks(self, album_id: str, user_id: str) -> list[dict]:
        query = {
            "userId": user_id,
            "ParentId": album_id,
            "IncludeItemTypes": "Audio",
            "SortBy": "ParentIndexNumber,IndexNumber,SortName",
            "Fields": "MediaSources,MediaStreams,RunTimeTicks,AlbumArtist,ProductionYear",
            "ImageTypeLimit": "1",
            "EnableImageTypes": "Primary",
            "Limit": 500,
        }
        result = self._query_items(query)
        return [normalize_item(item) for item in result.get("Items") or []]

    def search(self, term: str, user_id: str) -> dict:
        term = (term or "").strip()
        if not term:
            return {"artists": [], "albums": [], "songs": []}

        def run(item_type: str, fields: str | None, limit: int) -> list[dict]:
            query = {
                "userId": user_id,
                "IncludeItemTypes": item_type,
                "Recursive": "true",
                "SearchTerm": term,
                "SortBy": "SortName",
                "SortOrder": "Ascending",
                "ImageTypeLimit": "1",
                "EnableImageTypes": "Primary",
                "Limit": limit,
            }
            if fields:
                query["Fields"] = fields
            return [normalize_item(item) for item in self._query_items(query).get("Items") or []]

        with ThreadPoolExecutor(max_workers=3) as pool:
            artists_f = pool.submit(run, "MusicArtist", None, 8)
            albums_f = pool.submit(run, "MusicAlbum", "ProductionYear,AlbumArtist", 12)
            songs_f = pool.submit(run, "Audio", "MediaSources,MediaStreams,AlbumArtist,ProductionYear", 20)
            return {"artists": artists_f.result(), "albums": albums_f.result(), "songs": songs_f.result()}

    def lyrics(self, item_id: str) -> dict | None:
        try:
            response = self._get(f"Audio/{item_id}/Lyrics")
        except JellyfinError as error:
            if error.status in (404, 503):
                return None
            raise
        return parse_lyrics(response)

    # ---- media URLs -----------------------------------------------------

    def image_url(self, item_id: str, max_height: int = 620) -> str | None:
        if not item_id:
            return None
        query = {"maxHeight": max_height, "quality": 85}
        if self.token:
            query["api_key"] = self.token
        return self._url(f"Items/{item_id}/Images/Primary", query)

    def stream_url(self, item: dict) -> str:
        container = (item.get("stats") or {}).get("container")
        path = f"Audio/{item['id']}/stream" + (f".{container}" if container else "")
        query = {"static": "true"}
        if self.token:
            query["api_key"] = self.token
        return self._url(path, query)

    def report_playback_start(self, item: dict, play_session_id: str) -> None:
        self._post("Sessions/Playing", {
            "CanSeek": True,
            "ItemId": item["id"],
            "PlaySessionId": play_session_id,
            "IsPaused": False,
            "IsMuted": False,
            "PositionTicks": 0,
            "PlayMethod": "DirectStream",
            "RepeatMode": "RepeatNone",
            "PlaybackOrder": "Default",
        })

    def report_playback_progress(self, item: dict, play_session_id: str,
                                 position_seconds: float, is_paused: bool) -> None:
        self._post("Sessions/Playing/Progress", {
            "CanSeek": True,
            "ItemId": item["id"],
            "PlaySessionId": play_session_id,
            "IsPaused": is_paused,
            "IsMuted": False,
            "PositionTicks": int(position_seconds * 10_000_000),
            "PlayMethod": "DirectStream",
            "RepeatMode": "RepeatNone",
            "PlaybackOrder": "Default",
        })

    def report_playback_stopped(self, item: dict, play_session_id: str,
                                position_seconds: float, failed: bool = False) -> None:
        payload = {
            "ItemId": item["id"],
            "PlaySessionId": play_session_id,
            "PositionTicks": int(position_seconds * 10_000_000),
            "Failed": failed,
        }
        self._post("Sessions/Playing/Stopped", payload)
