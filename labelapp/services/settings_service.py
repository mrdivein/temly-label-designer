"""Persistent per-user data (%APPDATA%\\Temly): template library, profiles, workspace, saved sources.

File formats are unchanged from earlier versions; an earlier data folder is copied over on first start.
"""
import datetime
import json
import os
import re
import sys

from .datasource_service import extract_google_sheet_id
from ..paths import app_root

def create_session_dir():
    now = datetime.datetime.now()
    p = os.path.join(app_data_dir(), now.strftime("%Y-%m-%d"), "session_" + now.strftime("%H%M%S"))
    os.makedirs(p, exist_ok=True)
    return p


def safe_filename(s):
    s = re.sub(r'[<>:"/\\|?*]+', "_", str(s or "").strip())
    s = re.sub(r"\s+", "_", s)
    return s[:80] or "label"


DATA_DIR_NAME = "Temly"


def _looks_like_data_dir(path):
    """A user-data folder of an earlier version: it holds the workspace file and a template library."""
    return os.path.isfile(os.path.join(path, "workspace_v20.json")) and os.path.isdir(os.path.join(path, "templates"))


def _migrate_previous_data_dir(base, path):
    """Copy the data folder of an earlier version (found by its contents, not its name) into the new one, once."""
    try:
        names = sorted(os.listdir(base))
    except OSError:
        return
    for name in names:
        old = os.path.join(base, name)
        if name != DATA_DIR_NAME and os.path.isdir(old) and _looks_like_data_dir(old):
            try:
                import shutil
                shutil.copytree(old, path)
            except Exception:
                pass
            return


def app_data_dir():
    """Persistent user data that survives replacing/updating the application folder."""
    home = os.path.expanduser("~")
    base = os.environ.get("APPDATA") or os.path.join(home, *(("Library", "Application Support") if sys.platform == "darwin" else (".temly",)))
    path = os.path.join(base, DATA_DIR_NAME)
    if not os.path.isdir(path):
        _migrate_previous_data_dir(base, path)
    os.makedirs(path, exist_ok=True)
    return path

def persistent_template_dir():
    path = os.path.join(app_data_dir(), "templates")
    os.makedirs(path, exist_ok=True)
    return path

def bundled_template_dir():
    return os.path.join(app_root(), "templates")

def ensure_persistent_library():
    """Seed the bundled example templates into an empty library (first run), and migrate a legacy profile file.

    Examples are copied only while the library holds no template at all, so one the user deleted does not come
    back at the next start. User files are never overwritten.
    """
    td = persistent_template_dir()
    src = bundled_template_dir()
    if os.path.isdir(src) and not any(n.lower().endswith(".json") for n in os.listdir(td)):
        for name in os.listdir(src):
            if not name.lower().endswith(".json"):
                continue
            sp = os.path.join(src, name)
            dp = os.path.join(td, name)
            if not os.path.exists(dp):
                try:
                    import shutil
                    shutil.copy2(sp, dp)
                except Exception:
                    pass
    # Migrate a legacy profile file from an older portable app folder if present.
    legacy = os.path.join(app_root(), "printer_profiles.json")
    target = os.path.join(app_data_dir(), "printer_profiles.json")
    if os.path.exists(legacy) and not os.path.exists(target):
        try:
            import shutil
            shutil.copy2(legacy, target)
        except Exception:
            pass
    return td

def profiles_path():
    ensure_persistent_library()
    return os.path.join(app_data_dir(), "printer_profiles.json")

def load_profiles():
    p = profiles_path()
    if not os.path.exists(p):
        return {}
    try:
        with open(p, "r", encoding="utf-8") as f:
            data = json.load(f)
        return data if isinstance(data, dict) else {}
    except Exception:
        return {}

def save_profiles(data):
    with open(profiles_path(), "w", encoding="utf-8") as f:
        json.dump(data, f, ensure_ascii=False, indent=2)

def workspace_path():
    return os.path.join(app_data_dir(), "workspace_v20.json")

def working_copy_path():
    return os.path.join(app_data_dir(), "active_working_template.json")

def load_workspace_state():
    p = workspace_path()
    if not os.path.exists(p):
        return {}
    try:
        with open(p, "r", encoding="utf-8") as f:
            data = json.load(f)
        return data if isinstance(data, dict) else {}
    except Exception:
        return {}

def save_workspace_state(data):
    try:
        with open(workspace_path(), "w", encoding="utf-8") as f:
            json.dump(data or {}, f, ensure_ascii=False, indent=2)
    except Exception:
        pass

def sources_path():
    return os.path.join(app_data_dir(), "data_sources.json")

def load_sources():
    """Saved data sources: Google Sheets, Excel and JSON files, with the names given to files and when each was used."""
    base = {"sheets": [], "excel": [], "json": [], "names": {}, "used": {}}
    try:
        with open(sources_path(), "r", encoding="utf-8") as f:
            data = json.load(f)
        if isinstance(data, dict):
            base["sheets"] = [x for x in data.get("sheets", []) if isinstance(x, dict) and x.get("url")]
            for k in ("excel", "json"):
                base[k] = [x for x in data.get(k, []) if isinstance(x, str)]
            for k in ("names", "used"):
                if isinstance(data.get(k), dict):
                    base[k] = {str(p): str(v) for p, v in data[k].items()}
    except Exception:
        pass
    return base

def save_sources(data):
    try:
        with open(sources_path(), "w", encoding="utf-8") as f:
            json.dump(data, f, ensure_ascii=False, indent=2)
    except Exception:
        pass

def _sheet_key(url):
    try:
        return extract_google_sheet_id(url)
    except Exception:
        return str(url).strip()

def default_sheet_name(url, tab):
    sid = _sheet_key(url)
    return f"{tab or 'Sheet'} · …{str(sid)[-6:]}"

def remember_google_source(url, tab, name=None):
    """Insert/refresh a saved sheet (keyed by sheet id + tab), most recently used first."""
    data = load_sources()
    sid = _sheet_key(url)
    keep = []
    old_name = None
    for it in data["sheets"]:
        if _sheet_key(it["url"]) == sid and (it.get("tab") or "") == (tab or ""):
            old_name = it.get("name")
        else:
            keep.append(it)
    entry = {"name": (name or old_name or default_sheet_name(url, tab)), "url": url, "tab": tab or "",
             "last_used": datetime.datetime.now().isoformat(timespec="seconds")}
    data["sheets"] = [entry] + keep
    save_sources(data)
    return entry

def remember_file_source(kind, path):
    """Put an Excel or JSON file (kind "excel" | "json") at the front of the saved sources."""
    data = load_sources()
    data[kind] = [path] + [p for p in data[kind] if p != path][:49]
    data["used"][path] = datetime.datetime.now().isoformat(timespec="seconds")
    save_sources(data)

def remember_excel_source(path):
    remember_file_source("excel", path)

def google_source_id(url, tab):
    return f"google:{_sheet_key(url)}:{tab or ''}"

def list_sources():
    """Every saved source, most recently used first:
    {id, kind, name, location, tab, last_used, missing}. `location` is the sheet link or the file path."""
    data = load_sources()
    out = [{"id": google_source_id(it["url"], it.get("tab")), "kind": "google",
            "name": it.get("name") or default_sheet_name(it["url"], it.get("tab")), "location": it["url"],
            "tab": it.get("tab") or "", "last_used": it.get("last_used") or "", "missing": False} for it in data["sheets"]]
    for kind in ("excel", "json"):
        out += [{"id": f"{kind}:{p}", "kind": kind, "name": data["names"].get(p) or os.path.basename(p), "location": p,
                 "tab": "", "last_used": data["used"].get(p, ""), "missing": not os.path.exists(p)} for p in data[kind]]
    return sorted(out, key=lambda s: s["last_used"], reverse=True)

def find_source(source_id):
    return next((s for s in list_sources() if s["id"] == source_id), None)

def rename_source(source_id, name):
    """Name a saved source; an empty name goes back to the default one."""
    data = load_sources()
    name = (name or "").strip()
    kind, _, path = source_id.partition(":")
    if kind == "google":
        for it in data["sheets"]:
            if google_source_id(it["url"], it.get("tab")) == source_id:
                it["name"] = name or default_sheet_name(it["url"], it.get("tab"))
    elif name:
        data["names"][path] = name
    else:
        data["names"].pop(path, None)
    save_sources(data)

def remove_source(source_id):
    """Forget a saved source. The file or the sheet itself is not touched."""
    data = load_sources()
    kind, _, path = source_id.partition(":")
    if kind == "google":
        data["sheets"] = [it for it in data["sheets"] if google_source_id(it["url"], it.get("tab")) != source_id]
    elif kind in ("excel", "json"):
        data[kind] = [p for p in data[kind] if p != path]
        data["names"].pop(path, None)
        data["used"].pop(path, None)
    save_sources(data)

def backup_template_file(path, keep=5):
    if not path or not os.path.exists(path):
        return
    try:
        import shutil
        stem = os.path.splitext(os.path.basename(path))[0]
        bdir = os.path.join(app_data_dir(), "template_backups", stem)
        os.makedirs(bdir, exist_ok=True)
        stamp = datetime.datetime.now().strftime("%Y%m%d_%H%M%S_%f")
        shutil.copy2(path, os.path.join(bdir, stamp + ".json"))
        files = sorted([os.path.join(bdir,n) for n in os.listdir(bdir) if n.lower().endswith('.json')], reverse=True)
        for old in files[int(keep):]:
            try: os.remove(old)
            except Exception: pass
    except Exception:
        pass
