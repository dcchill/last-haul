"""Downloads: retries, timeouts, progress, cancellation, resume, checksum.

Uses urllib with the default SSL context. Certificate validation is never disabled.
"""
from __future__ import annotations

import hashlib
import json
import os
import ssl
import time
import urllib.error
import urllib.request
from pathlib import Path
from typing import Callable, Optional

USER_AGENT = "LastHaulGeoWorld/1.0 (offline-friendly map builder; contact: none)"


class Cancelled(Exception):
    pass


class DownloadError(Exception):
    """A failure with a human-readable explanation."""


def _ctx() -> ssl.SSLContext:
    return ssl.create_default_context()      # verifies certificates and host names


def open_url(url: str, timeout: float = 30.0, headers: Optional[dict] = None, data: Optional[bytes] = None):
    req = urllib.request.Request(url, data=data, headers={"User-Agent": USER_AGENT, **(headers or {})})
    return urllib.request.urlopen(req, timeout=timeout, context=_ctx())


def explain(err: Exception, url: str) -> str:
    if isinstance(err, urllib.error.HTTPError):
        return f"{url} answered HTTP {err.code} {err.reason}."
    if isinstance(err, urllib.error.URLError):
        r = err.reason
        if isinstance(r, ssl.SSLError):
            return (f"The secure connection to {url} could not be verified ({r}). Certificate checking is never "
                    "turned off; check the computer's date/time, proxy or antivirus HTTPS scanning.")
        return f"Could not reach {url}: {r}. Check the internet connection (cached data still works offline)."
    if isinstance(err, TimeoutError):
        return f"{url} did not answer in time."
    return f"{url}: {err}"


def fetch_bytes(url: str, timeout: float = 60.0, retries: int = 3, data: Optional[bytes] = None,
                headers: Optional[dict] = None, cancel: Optional[Callable[[], None]] = None) -> bytes:
    last: Optional[Exception] = None
    for attempt in range(retries + 1):
        if cancel:
            cancel()
        try:
            with open_url(url, timeout, headers, data) as r:
                return r.read()
        except urllib.error.HTTPError as e:
            last = e
            if e.code in (400, 401, 403, 404, 413):     # retrying cannot help
                break
        except (urllib.error.URLError, TimeoutError, ConnectionError, ssl.SSLError) as e:
            last = e
        time.sleep(min(30, 2 ** attempt))
    raise DownloadError(explain(last, url)) from last


def download(url: str, dest: Path, *, timeout: float = 30.0, retries: int = 4,
             progress: Optional[Callable[[int, int], None]] = None,
             cancel: Optional[Callable[[], None]] = None, md5_url: Optional[str] = None,
             expected_md5: Optional[str] = None) -> Path:
    """Resumable download to dest (via dest.part). Returns dest. Raises DownloadError/Cancelled."""
    dest = Path(dest)
    dest.parent.mkdir(parents=True, exist_ok=True)
    part = dest.with_suffix(dest.suffix + ".part")
    if md5_url and not expected_md5:
        try:
            txt = fetch_bytes(md5_url, timeout, 2, cancel=cancel).decode().split()
            expected_md5 = txt[0] if txt else None
        except DownloadError:
            expected_md5 = None
    last: Optional[Exception] = None
    for attempt in range(retries + 1):
        try:
            have = part.stat().st_size if part.exists() else 0
            hdr = {"Range": f"bytes={have}-"} if have else {}
            with open_url(url, timeout, hdr) as r:
                code = getattr(r, "status", 200)
                total = int(r.headers.get("Content-Length") or 0)
                if code == 206:
                    total += have
                else:
                    have = 0                            # server ignored Range: restart
                mode = "ab" if have else "wb"
                done = have
                with open(part, mode) as f:
                    while True:
                        if cancel:
                            cancel()
                        chunk = r.read(1 << 20)
                        if not chunk:
                            break
                        f.write(chunk)
                        done += len(chunk)
                        if progress:
                            progress(done, total)
            if total and part.stat().st_size != total:
                raise DownloadError(f"Incomplete download ({part.stat().st_size} of {total} bytes).")
            break
        except Cancelled:
            raise
        except urllib.error.HTTPError as e:
            if e.code == 416 and part.exists():          # already complete
                break
            last = e
            if e.code in (400, 401, 403, 404):
                raise DownloadError(explain(e, url)) from e
        except (urllib.error.URLError, TimeoutError, ConnectionError, ssl.SSLError, DownloadError) as e:
            last = e
        if attempt == retries:
            raise DownloadError(explain(last, url) + f" Gave up after {retries + 1} attempts; "
                                "partial data is kept so the next try resumes.") from last
        time.sleep(min(30, 2 ** attempt))
    if expected_md5:
        h = hashlib.md5()
        with open(part, "rb") as f:
            for b in iter(lambda: f.read(8 << 20), b""):
                h.update(b)
        if h.hexdigest().lower() != expected_md5.lower():
            part.unlink(missing_ok=True)
            raise DownloadError(f"Checksum mismatch for {url}; the file was discarded. Try again.")
    os.replace(part, dest)
    return dest


def fetch_json(url: str, timeout: float = 60.0, retries: int = 3, **kw):
    return json.loads(fetch_bytes(url, timeout, retries, **kw).decode("utf-8"))
