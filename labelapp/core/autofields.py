"""Automatic fields: serial counter, print date and use-by date, print-time inputs, and print conditions.

System tokens use the normal placeholder syntax with an @ in front:
    {{@STT}}   serial number of this label in the print job ("001", formatted by cfg["counter"])
    {{@TONG}}  number of labels in the job (for "Thùng 3/20")
    {{@NGAY}}  print date, {{@HSD}} print date + shelf life, {{@GIO}} print time (formatted by cfg["dates"])
Print-time inputs (cfg["prompts"]) are asked for just before printing and fill {{Name}} like a data column.
"""
import calendar
import copy
import datetime
import json
import os
import re

COUNTER_TOKENS = ("@STT", "@TONG")
DATE_TOKENS = ("@NGAY", "@HSD", "@GIO")
SYSTEM_TOKENS = COUNTER_TOKENS + DATE_TOKENS
_COUNTER_RE = re.compile(r"\{\{\s*@(STT|TONG)\s*\}\}", re.IGNORECASE)

# Values typed in the print-time dialog for the job that is about to print (name -> text).
RUNTIME = {"inputs": {}, "now": None}

COUNTER_DEFAULTS = {"start": 1, "step": 1, "digits": 3, "mode": "job"}
DATE_DEFAULTS = {"format": "dd/MM/yyyy", "time_format": "HH:mm", "shelf": 0, "shelf_unit": "days"}
DATE_FORMATS = ["dd/MM/yyyy", "dd-MM-yyyy", "dd.MM.yy", "yyyy-MM-dd", "MM/yyyy", "dd MMM yyyy"]
CONDITION_OPS = ["filled", "empty", "eq", "ne", "contains", "gte", "lte"]


def token_key(key):
    """"@hsd:yyMMdd" -> "@HSD" (the part after a colon is that token's own date format)."""
    return str(key or "").split(":", 1)[0].strip().upper()


def token_format(key):
    parts = str(key or "").split(":", 1)
    return parts[1].strip() if len(parts) == 2 and parts[1].strip() else None


def is_system(key):
    return token_key(key) in SYSTEM_TOKENS


def counter_settings(cfg):
    c = dict(COUNTER_DEFAULTS)
    c.update({k: v for k, v in dict((cfg or {}).get("counter") or {}).items() if v is not None})
    for k in ("start", "step", "digits"):
        try:
            c[k] = int(c[k])
        except Exception:
            c[k] = COUNTER_DEFAULTS[k]
    c["digits"] = max(0, min(12, c["digits"]))
    c["step"] = c["step"] or 1
    return c


def date_settings(cfg):
    d = dict(DATE_DEFAULTS)
    d.update({k: v for k, v in dict((cfg or {}).get("dates") or {}).items() if v is not None})
    try:
        d["shelf"] = int(d["shelf"])
    except Exception:
        d["shelf"] = 0
    if d.get("shelf_unit") not in ("days", "months"):
        d["shelf_unit"] = "days"
    return d


def format_counter(cfg, seq):
    c = counter_settings(cfg)
    value = c["start"] + (int(seq) - 1) * c["step"]
    s = str(abs(value)).zfill(c["digits"])
    return ("-" + s) if value < 0 else s


_MONTHS_VI = ["Th1", "Th2", "Th3", "Th4", "Th5", "Th6", "Th7", "Th8", "Th9", "Th10", "Th11", "Th12"]


def format_date(d, fmt):
    """Qt-style pattern (dd, MM, MMM, yyyy, yy, HH, mm) -> text. Unknown letters stay as they are."""
    def sub(m):
        t = m.group(0)
        return {"yyyy": f"{d.year:04d}", "yy": f"{d.year % 100:02d}", "MMM": _MONTHS_VI[d.month - 1],
                "MM": f"{d.month:02d}", "dd": f"{d.day:02d}", "HH": f"{getattr(d, 'hour', 0):02d}",
                "mm": f"{getattr(d, 'minute', 0):02d}"}.get(t, t)
    return re.sub(r"yyyy|yy|MMM|MM|dd|HH|mm", sub, str(fmt or "dd/MM/yyyy"))


def add_months(d, n):
    m = d.month - 1 + n
    y = d.year + m // 12
    m = m % 12 + 1
    return d.replace(year=y, month=m, day=min(d.day, calendar.monthrange(y, m)[1]))


def now():
    return RUNTIME.get("now") or datetime.datetime.now()


def expiry(cfg, when=None):
    d = date_settings(cfg)
    when = when or now()
    if d["shelf_unit"] == "months":
        return add_months(when, d["shelf"])
    return when + datetime.timedelta(days=d["shelf"])


def date_value(cfg, key, when=None):
    d = date_settings(cfg)
    when = when or now()
    k, own = token_key(key), token_format(key)
    if k == "@NGAY":
        return format_date(when, own or d["format"])
    if k == "@HSD":
        return format_date(expiry(cfg, when), own or d["format"])
    if k == "@GIO":
        return format_date(when, own or d.get("time_format") or "HH:mm")
    return None


def prompts(cfg):
    out = []
    for p in (cfg or {}).get("prompts") or []:
        name = str(p.get("name", "")).strip()
        if name:
            out.append({"name": name, "label": str(p.get("label") or name), "default": str(p.get("default") or ""),
                        "hint": str(p.get("hint") or ""), "required": p.get("required", True) is not False,
                        "remember": p.get("remember", True) is not False})
    return out


def prompt_value(cfg, name, preview=False):
    """Value for a print-time input; None when `name` is not one. Preview shows a sample instead of nothing."""
    for p in prompts(cfg):
        if p["name"].casefold() == str(name).strip().casefold():
            v = RUNTIME["inputs"].get(p["name"])
            if v in (None, ""):
                v = p["default"]
            if not v and preview:
                v = f"[{p['label']}]"
            return str(v or "")
    return None


def has_counter_tokens(cfg):
    for e in (cfg or {}).get("elements", []):
        for k in ("text", "value"):
            if isinstance(e.get(k), str) and _COUNTER_RE.search(e[k]):
                return True
    return False


def resolve_counter_tokens(cfg, seq, total):
    """Copy of a bound cfg with {{@STT}} / {{@TONG}} filled for one physical label."""
    out = copy.deepcopy(cfg)
    stt = format_counter(cfg, seq)

    def repl(m):
        return stt if m.group(1).upper() == "STT" else str(int(total))
    for e in out.get("elements", []):
        for k in ("text", "value"):
            if isinstance(e.get(k), str):
                e[k] = _COUNTER_RE.sub(repl, e[k])
    return out


# ---- conditions -------------------------------------------------------------------------------------------------
def _num(v):
    try:
        return float(str(v).replace(",", "").strip())
    except Exception:
        return None


def eval_condition(cond, value):
    """True when an element with condition `cond` prints, given the resolved field `value`."""
    if not cond or not cond.get("field"):
        return True
    op = cond.get("op", "filled")
    v = str(value if value is not None else "").strip()
    want = str(cond.get("value", "") or "").strip()
    if op == "filled":
        return bool(v)
    if op == "empty":
        return not v
    if op == "eq":
        return v.casefold() == want.casefold()
    if op == "ne":
        return v.casefold() != want.casefold()
    if op == "contains":
        return want.casefold() in v.casefold()
    if op in ("gte", "lte"):
        a, b = _num(v), _num(want)
        if a is None or b is None:
            return False
        return a >= b if op == "gte" else a <= b
    return True


def describe_condition(cond):
    """Short Vietnamese sentence for the inspector card."""
    if not cond or not cond.get("field"):
        return "Luôn in"
    f, op, val = cond.get("field"), cond.get("op", "filled"), cond.get("value", "")
    return {"filled": f"In khi {f} có dữ liệu", "empty": f"In khi {f} để trống",
            "eq": f"In khi {f} = {val}", "ne": f"In khi {f} khác {val}",
            "contains": f"In khi {f} chứa “{val}”", "gte": f"In khi {f} ≥ {val}",
            "lte": f"In khi {f} ≤ {val}"}.get(op, "Luôn in")


# ---- counter that continues between print jobs -----------------------------------------------------------------
def _store_path():
    from ..services.settings_service import app_data_dir
    return os.path.join(app_data_dir(), "counters.json")


def _load_store():
    try:
        with open(_store_path(), "r", encoding="utf-8") as f:
            return json.load(f)
    except Exception:
        return {}


def counter_key(cfg, name=""):
    c = dict((cfg or {}).get("counter") or {})
    return str(c.get("key") or name or "default")


def continued_offset(cfg, name=""):
    """Labels already numbered by earlier jobs of this template (0 when the counter restarts each job)."""
    if counter_settings(cfg)["mode"] != "continue":
        return 0
    return int(_load_store().get(counter_key(cfg, name), 0))


def record_printed(cfg, name, count):
    if counter_settings(cfg)["mode"] != "continue" or count <= 0:
        return
    store = _load_store()
    key = counter_key(cfg, name)
    store[key] = int(store.get(key, 0)) + int(count)
    try:
        with open(_store_path(), "w", encoding="utf-8") as f:
            json.dump(store, f, ensure_ascii=False, indent=1)
    except Exception:
        pass


def reset_counter(cfg, name=""):
    store = _load_store()
    store.pop(counter_key(cfg, name), None)
    try:
        with open(_store_path(), "w", encoding="utf-8") as f:
            json.dump(store, f, ensure_ascii=False, indent=1)
    except Exception:
        pass
