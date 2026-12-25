"""Google Sheet / Excel / JSON data sources."""
import csv
import json
import os
import re
import urllib.parse
import urllib.request

def extract_google_sheet_id(url_or_id):
    s = str(url_or_id).strip()
    if not s:
        raise ValueError("Google Sheet URL/ID is empty.")
    m = re.search(r"/spreadsheets/d/([a-zA-Z0-9-_]+)", s)
    if m:
        return m.group(1)
    if re.fullmatch(r"[a-zA-Z0-9-_]{20,}", s):
        return s
    raise ValueError("Could not detect Google Sheet ID.")

def google_sheet_csv_url(url_or_id, sheet_name=None):
    sid = extract_google_sheet_id(url_or_id)
    url = f"https://docs.google.com/spreadsheets/d/{sid}/gviz/tq?tqx=out:csv"
    if sheet_name:
        url += "&sheet=" + urllib.parse.quote(str(sheet_name))
    return url

def make_unique_headers(raw_headers):
    """Keep every source column addressable, including blanks and duplicate names."""
    out = []
    seen = {}
    for i, v in enumerate(raw_headers):
        base = str(v).strip() if v is not None else ""
        if not base:
            base = f"Column_{i+1}"
        key = base.casefold()
        seen[key] = seen.get(key, 0) + 1
        if seen[key] > 1:
            base = f"{base} ({seen[key]})"
        out.append(base)
    return out

def fetch_google_sheet_rows(url_or_id, sheet_name=None):
    req = urllib.request.Request(
        google_sheet_csv_url(url_or_id, sheet_name),
        headers={"User-Agent": "Mozilla/5.0 Temly"}
    )
    try:
        with urllib.request.urlopen(req, timeout=20) as resp:
            raw = resp.read()
    except Exception as e:
        raise RuntimeError("Cannot read Google Sheet. Share it as 'Anyone with the link - Viewer' or use Excel.\n\n" + str(e))
    rows = list(csv.reader(raw.decode("utf-8-sig", errors="replace").splitlines()))
    if not rows:
        return [], []
    headers = make_unique_headers(rows[0])
    data = []
    for r in rows[1:]:
        if not any(str(v).strip() for v in r):
            continue
        row = {}
        for i, h in enumerate(headers):
            row[h] = r[i] if i < len(r) else ""
        data.append(row)
    return headers, data

def _flat_record(obj, prefix=""):
    """One JSON object as a flat row: {"size": {"w": 5}} -> {"size.w": 5}; simple lists become "a, b"."""
    out = {}
    for k, v in obj.items():
        key = f"{prefix}{k}"
        if isinstance(v, dict):
            out.update(_flat_record(v, key + "."))
        elif isinstance(v, list):
            simple = all(not isinstance(x, (dict, list)) for x in v)
            out[key] = ", ".join("" if x is None else str(x) for x in v) if simple else json.dumps(v, ensure_ascii=False)
        else:
            out[key] = v
    return out

def _json_table(items):
    """(headers, rows) of a JSON list: objects, or lists whose first entry holds the column names."""
    if items and all(isinstance(x, list) for x in items):
        headers = make_unique_headers(items[0])
        rows = [{h: (r[i] if i < len(r) else None) for i, h in enumerate(headers)} for r in items[1:]]
    else:
        flat = [_flat_record(x) for x in items if isinstance(x, dict)]
        headers = list(dict.fromkeys(k for r in flat for k in r))
        rows = [{h: r.get(h) for h in headers} for r in flat]
    return headers, [r for r in rows if any(v not in (None, "") for v in r.values())]

def read_json_tables(path):
    """{table name: (headers, rows)} of a JSON or JSON Lines file. A list is one table; an object with several
    lists inside gives one table per list, chosen in the UI like the sheets of an Excel file."""
    with open(path, "r", encoding="utf-8-sig") as f:
        text = f.read()
    try:
        data = json.loads(text)
    except ValueError as e:
        try:                                                 # JSON Lines: one object per line
            data = [json.loads(line) for line in text.splitlines() if line.strip()]
        except ValueError:
            data = None
        if not data:
            raise RuntimeError(f"The JSON file is not valid: {e}")
    if isinstance(data, dict) and "elements" in data and "width_mm" in data:
        raise RuntimeError("This JSON file is a label template, not data. Open it with File > Import template.")
    if isinstance(data, list):
        candidates = {"": data}
    elif isinstance(data, dict):
        candidates = {str(k): v for k, v in data.items() if isinstance(v, list) and any(isinstance(x, (dict, list)) for x in v)}
        if not candidates:
            nested = list(data.values())
            candidates = {"": nested if nested and all(isinstance(v, dict) for v in nested) else [data]}
    else:
        candidates = {}
    tables = {k: _json_table(v) for k, v in candidates.items()}
    tables = {k: t for k, t in tables.items() if t[1]}
    if not tables:
        raise RuntimeError("No data rows found in the JSON file.")
    return tables

def normalize_search_text(v):
    return "" if v is None else str(v).strip().lower()


# ----------------------------
# Loaded data set (rows + search + current row) shared by the UI
# ----------------------------
_PREFERRED_SEARCH_COLUMNS = ["Barcode", "UPC", "UPC/EAN", "EAN", "Model", "SKU", "Brand", "Brand Name"]


class DataSet:
    """Rows from an Excel sheet, a Google Sheet tab or a JSON file plus the filter / current-row state.

    Row dicts are keyed by (made-unique) header names exactly as the original application did, so templates and
    {{Column}} bindings behave identically.
    """

    def __init__(self):
        self.headers = []
        self.rows = []
        self.filtered = []          # indices into rows
        self.current = 0
        self.kind = ''              # 'excel' | 'google' | 'json' | ''
        self.label = ''
        self.title = ''             # name shown for a file source
        self.path = ''
        self.sheet_names = []
        self.sheet = ''
        self._wb = None
        self._tables = {}

    # -- loading
    def load_excel(self, path, sheet=None, title=None):
        from openpyxl import load_workbook
        self.close()
        wb = load_workbook(path, data_only=True, read_only=True)
        self._wb = wb
        self.kind = 'excel'
        self.path = path
        self.title = title or os.path.basename(path)
        self.sheet_names = list(wb.sheetnames)
        name = sheet if sheet in self.sheet_names else (self.sheet_names[0] if self.sheet_names else '')
        self.load_sheet(name)

    def load_json(self, path, table=None, title=None):
        tables = read_json_tables(path)
        self.close()
        self._tables = tables
        self.kind = 'json'
        self.path = path
        self.title = title or os.path.basename(path)
        self.sheet_names = list(tables)
        self.load_sheet(table if table in tables else self.sheet_names[0])

    def set_title(self, title):
        self.title = title
        self.label = title if self.kind == 'google' or not self.sheet else f"{title} · {self.sheet}"

    def load_sheet(self, name):
        if self.kind == 'json':
            self.sheet = name
            self.headers, self.rows = self._tables[name]
            self.set_title(self.title)
            self.reset_filter()
            return
        if not self._wb:
            return
        self.sheet = name
        values = list(self._wb[name].iter_rows(values_only=True))
        self.set_title(self.title)
        if not values:
            self.headers, self.rows = [], []
        else:
            self.headers = make_unique_headers(values[0])
            self.rows = []
            for r in values[1:]:
                row = {}
                has_value = False
                for i, h in enumerate(self.headers):
                    v = r[i] if i < len(r) else None
                    row[h] = v
                    if v not in (None, ""):
                        has_value = True
                if has_value:
                    self.rows.append(row)
        self.reset_filter()

    def set_google(self, headers, rows, url, tab, name=None):
        self.close()
        self.kind = 'google'
        self.headers, self.rows = headers, rows
        self.sheet_names = [tab or 'Google Sheet']
        self.sheet = self.sheet_names[0]
        self.label = name or f"Google Sheet · {tab or ''}".strip(' ·')
        self.reset_filter()

    def close(self):
        if self._wb is not None:
            try:
                self._wb.close()
            except Exception:
                pass
        self._wb = None
        self._tables = {}

    # -- filtering / navigation
    def reset_filter(self):
        self.filtered = list(range(len(self.rows)))
        self.current = self.filtered[0] if self.filtered else 0

    def search(self, query):
        q = normalize_search_text(query)
        if not q:
            self.filtered = list(range(len(self.rows)))
        else:
            matches = []
            for i, row in enumerate(self.rows):
                values = []
                seen = set()
                for c in _PREFERRED_SEARCH_COLUMNS:
                    if c in row:
                        values.append(normalize_search_text(row.get(c)))
                        seen.add(c)
                for c, v in row.items():
                    if c not in seen:
                        values.append(normalize_search_text(v))
                if any(q in v for v in values):
                    matches.append(i)
            self.filtered = matches
        if self.filtered and self.current not in self.filtered:
            self.current = self.filtered[0]

    def best_match(self, query):
        """Row index for Enter in the search box: exact barcode match wins, else the first filtered row."""
        if not self.filtered:
            return None
        q = normalize_search_text(query)
        for i in self.filtered:
            row = self.rows[i]
            for c in ("Barcode", "UPC", "UPC/EAN", "EAN"):
                if c in row and normalize_search_text(row.get(c)) == q:
                    return i
        return self.filtered[0]

    @property
    def current_row(self):
        if self.rows and 0 <= self.current < len(self.rows):
            return self.rows[self.current]
        return None
