"""OTA updates from the GitHub Releases of this (public) repository (no UI toolkit; used by bridge/update_controller).

Each GitHub Release of ``UPDATE_REPO`` carries the installer and a ``latest.json`` manifest:
    {"version": "22.1.0", "file": "Temly-Setup-22.1.0.exe", "sha256": "<hex>", "size": 12345}
``releases/latest/download/latest.json`` always points at the newest release and is not subject to the
GitHub API rate limit. The installer is downloaded into %LOCALAPPDATA%, its size and SHA-256 are checked,
and only then is it offered for install. Installing runs it silently; it closes and restarts the app.
On macOS the manifest is ``latest-mac-<arm64|x86_64>.json`` and the file a .dmg, whose Temly.app replaces the running one.
"""
import hashlib
import json
import os
import platform
import re
import subprocess
import sys
import tempfile
import urllib.error
import urllib.request

from ..version import UPDATE_REPO, __version__

USER_AGENT = "temly-updater/" + __version__
_FILE_RE = re.compile(r"^[A-Za-z0-9._-]+\.(exe|dmg)$")


class UpdateError(Exception):
    pass


def parse_version(v):
    """'v22.1.0' -> (22, 1, 0). Missing parts count as 0; anything unparsable as (0,)."""
    nums = re.findall(r"\d+", str(v or "").split("-")[0].split("+")[0])
    t = tuple(int(n) for n in nums[:4]) or (0,)
    while len(t) > 1 and t[-1] == 0:
        t = t[:-1]
    return t


def is_newer(remote, local=__version__):
    return parse_version(remote) > parse_version(local)


def manifest_name():
    return "latest-mac-%s.json" % platform.machine() if sys.platform == "darwin" else "latest.json"


def manifest_url(repo=UPDATE_REPO):
    return os.environ.get("TEMLY_UPDATE_MANIFEST") or \
        "https://github.com/%s/releases/latest/download/%s" % (repo, manifest_name())


def installer_url(manifest, repo=UPDATE_REPO):
    base = os.environ.get("TEMLY_UPDATE_BASE") or "https://github.com/%s/releases/download" % repo
    return "%s/v%s/%s" % (base.rstrip("/"), manifest["version"], manifest["file"])


def updates_supported():
    """Only the installed app updates itself; a source checkout is updated with git. A Mac app that still runs from
    the disk image, or from a folder this user cannot write to, cannot replace itself."""
    if not getattr(sys, "frozen", False):
        return False
    return sys.platform.startswith("win") or (sys.platform == "darwin" and mac_app_replaceable(mac_app_path()))


def mac_app_path():
    """.../Temly.app of the running program (sys.executable is Temly.app/Contents/MacOS/Temly)."""
    return os.path.dirname(os.path.dirname(os.path.dirname(os.path.realpath(sys.executable))))


def mac_app_replaceable(app):
    return (app.endswith(".app") and "/AppTranslocation/" not in app and not app.startswith("/Volumes/")
            and os.access(os.path.dirname(app), os.W_OK) and os.access(app, os.W_OK))


def updates_dir():
    base = os.environ.get("LOCALAPPDATA") or (os.path.expanduser("~/Library/Caches") if sys.platform == "darwin" else tempfile.gettempdir())
    path = os.path.join(base, "Temly", "updates")
    os.makedirs(path, exist_ok=True)
    return path


def _open(url, timeout):
    req = urllib.request.Request(url, headers={"User-Agent": USER_AGENT, "Cache-Control": "no-cache"})
    return urllib.request.urlopen(req, timeout=timeout)


def validate_manifest(m):
    if not isinstance(m, dict):
        raise UpdateError("Update manifest is not an object")
    ver, name, digest = str(m.get("version") or ""), str(m.get("file") or ""), str(m.get("sha256") or "").lower()
    if not re.fullmatch(r"\d+(\.\d+){0,3}", ver):
        raise UpdateError("Update manifest has no valid version")
    if not _FILE_RE.match(name):
        raise UpdateError("Update manifest has no valid installer name")
    if not re.fullmatch(r"[0-9a-f]{64}", digest):
        raise UpdateError("Update manifest has no SHA-256")
    size = m.get("size")
    return {"version": ver, "file": name, "sha256": digest, "size": int(size) if size else 0,
            "notes": str(m.get("notes") or "")}


def fetch_manifest(url=None, timeout=15):
    """The newest version, or None on a Mac while the newest release has no Mac file yet (it is added after Windows)."""
    try:
        with _open(url or manifest_url(), timeout) as r:
            data = json.loads(r.read(256 * 1024).decode("utf-8"))
    except UpdateError:
        raise
    except Exception as e:
        if sys.platform == "darwin" and isinstance(e, urllib.error.HTTPError) and e.code == 404:
            return None
        raise UpdateError("Could not read update information: %s" % (getattr(e, "reason", None) or e))
    return validate_manifest(data)


def sha256_file(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1024 * 1024), b""):
            h.update(chunk)
    return h.hexdigest()


def verified_installer(manifest, folder=None):
    """Path of an already downloaded installer that matches the manifest, else None."""
    p = os.path.join(folder or updates_dir(), manifest["file"])
    try:
        if os.path.isfile(p) and sha256_file(p) == manifest["sha256"]:
            return p
    except OSError:
        pass
    return None


def download(manifest, folder=None, progress=None, url=None, timeout=30):
    """Download the installer, check size and SHA-256, return its path. Old installers are removed."""
    folder = folder or updates_dir()
    done = verified_installer(manifest, folder)
    if done:
        return done
    final = os.path.join(folder, manifest["file"])
    part = final + ".part"
    h = hashlib.sha256()
    got = 0
    try:
        with _open(url or installer_url(manifest), timeout) as r, open(part, "wb") as out:
            total = manifest["size"] or int(r.headers.get("Content-Length") or 0)
            while True:
                chunk = r.read(256 * 1024)
                if not chunk:
                    break
                out.write(chunk)
                h.update(chunk)
                got += len(chunk)
                if progress and total:
                    progress(min(100.0, got * 100.0 / total))
    except Exception as e:
        _remove(part)
        raise UpdateError("Download failed: %s" % (getattr(e, "reason", None) or e))
    if manifest["size"] and got != manifest["size"]:
        _remove(part)
        raise UpdateError("Download incomplete (%d of %d bytes)" % (got, manifest["size"]))
    if h.hexdigest() != manifest["sha256"]:
        _remove(part)
        raise UpdateError("Downloaded installer failed the checksum; it was deleted")
    os.replace(part, final)
    for name in os.listdir(folder):                 # keep only the installer that is about to be used
        if name != manifest["file"]:
            _remove(os.path.join(folder, name))
    return final


def installer_command(path, relaunch=True):
    """Silent Inno Setup install. The installer closes the running app and, unless told not to, restarts it."""
    cmd = [path, "/VERYSILENT", "/SUPPRESSMSGBOXES", "/NORESTART", "/CLOSEAPPLICATIONS"]
    if not relaunch:
        cmd.append("/NORELAUNCH=1")
    return cmd


# Waits for the app to quit, copies the new one next to it, and only then swaps them: a failed copy leaves the old app.
_MAC_INSTALL = """
dmg="$1"; app="$2"; pid="$3"; relaunch="$4"
for i in $(seq 1 300); do kill -0 "$pid" 2>/dev/null || break; sleep 0.2; done
vol=$(mktemp -d /tmp/temly-update.XXXXXX)
if hdiutil attach "$dmg" -nobrowse -readonly -quiet -mountpoint "$vol"; then
  rm -rf "$app.new" "$app.old"
  if ditto "$vol/Temly.app" "$app.new" && mv "$app" "$app.old"; then
    if mv "$app.new" "$app"; then rm -rf "$app.old"; else mv "$app.old" "$app"; fi
  fi
  rm -rf "$app.new"
  hdiutil detach "$vol" -quiet || hdiutil detach "$vol" -force -quiet
fi
rmdir "$vol"
[ "$relaunch" = 1 ] && open "$app"
"""


def mac_install_command(path, app, pid, relaunch=True):
    return ["/bin/bash", "-c", _MAC_INSTALL, "temly-update", path, app, str(pid), "1" if relaunch else "0"]


def launch_installer(path, relaunch=True):
    if sys.platform == "darwin":
        subprocess.Popen(mac_install_command(path, mac_app_path(), os.getpid(), relaunch), close_fds=True, start_new_session=True,
                         stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        return
    flags = 0
    if sys.platform.startswith("win"):
        flags = getattr(subprocess, "DETACHED_PROCESS", 0) | getattr(subprocess, "CREATE_NEW_PROCESS_GROUP", 0)
    subprocess.Popen(installer_command(path, relaunch), close_fds=True, creationflags=flags)


def _remove(p):
    try:
        os.remove(p)
    except OSError:
        pass
