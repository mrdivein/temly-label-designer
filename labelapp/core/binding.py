"""Data binding: {{Column}} placeholders, per-element text options, and row -> template resolution."""
import copy

from . import autofields
from .models import PLACEHOLDER_RE, is_printed, normalize_cfg

def format_binding_value(key, v):
    if v is None:
        return ""
    if key.lower() == "price":
        if isinstance(v, (int, float)):
            return f"{int(round(v)):,} VNĐ"
        s = str(v).strip()
        if not s:
            return ""
        compact = s.replace(",", "").replace(".", "").replace(" ", "")
        if compact.isdigit():
            return f"{int(compact):,} VNĐ"
        return s
    if key.lower() == "barcode":
        if isinstance(v, float) and v.is_integer():
            return str(int(v))
        return str(v).strip()
    if isinstance(v, float) and v.is_integer():
        return str(int(v))
    return str(v)

def resolve_row_value(row, column_name):
    """Resolve a source column dynamically. Exact header wins; trimmed/case-insensitive is fallback."""
    if column_name in row:
        return row.get(column_name, "")
    wanted = str(column_name).strip().casefold()
    for k, v in row.items():
        if str(k).strip().casefold() == wanted:
            return v
    return ""

def replace_placeholders(value, row, bindings, cfg=None, preview=False):
    """Fill {{Field}} from the row. With `cfg`, system tokens and print-time inputs are filled too; the serial
    counter tokens stay in place (they differ per printed label and are filled by the print service).
    `row=None` leaves data columns untouched (designing with no data loaded)."""
    if not isinstance(value, str):
        return value
    def repl(m):
        key = m.group(1).strip()
        if cfg is not None:
            k = autofields.token_key(key)
            if k in autofields.COUNTER_TOKENS:
                return m.group(0)
            if k in autofields.DATE_TOKENS:
                return autofields.date_value(cfg, key)
            pv = autofields.prompt_value(cfg, key, preview)
            if pv is not None:
                return pv
        if row is None:
            return m.group(0)
        col = bindings.get(key, key)
        return format_binding_value(key, resolve_row_value(row, col))
    return PLACEHOLDER_RE.sub(repl, value)


def field_value(cfg, row, bindings, field, preview=False):
    """Resolved text of one field name (data column, print-time input or system token)."""
    return replace_placeholders("{{" + str(field).strip() + "}}", row or {}, bindings, cfg, preview)


def element_prints(cfg, e, row, bindings, preview=False):
    """False when the element's condition hides it for this row ("show_if" text, or the structured "cond")."""
    if e.get("show_if") and not replace_placeholders(str(e["show_if"]), row, bindings, cfg, preview).strip():
        return False
    cond = e.get("cond")
    if isinstance(cond, dict) and cond.get("field"):
        if row is None and not autofields.is_system(cond["field"]) and autofields.prompt_value(cfg, cond["field"]) is None:
            return True                  # no data loaded: keep it visible while designing
        return autofields.eval_condition(cond, field_value(cfg, row, bindings, cond["field"], preview))
    return True

def apply_text_options(e, text):
    """Per-element text formatting: transform (upper/lower/title), prefix, suffix. Skipped when the text is empty."""
    text = str(text)
    if not text.strip():
        return text
    mode = str(e.get("transform", "") or "").lower()
    if mode == "upper":
        text = text.upper()
    elif mode == "lower":
        text = text.lower()
    elif mode == "title":
        text = text.title()
    return f"{e.get('prefix', '') or ''}{text}{e.get('suffix', '') or ''}"

def bind_row_to_template(template_cfg, row, preview=False):
    """Template with one data row applied. `row=None` fills only dates and print-time inputs (no data loaded).
    `preview` shows a sample for print-time inputs that have no value yet."""
    cfg = copy.deepcopy(normalize_cfg(template_cfg))
    bindings = dict(cfg.get("data_bindings", {}))
    # Conditions are judged on the template's own text, before anything is replaced.
    cfg["elements"] = [e for e in cfg["elements"] if element_prints(cfg, e, row, bindings, preview)]
    for e in cfg["elements"]:
        if "text" in e:
            e["text"] = replace_placeholders(e["text"], row, bindings, cfg, preview)
            if row is not None:
                e["text"] = apply_text_options(e, e["text"])
        if "value" in e:
            e["value"] = replace_placeholders(e["value"], row, bindings, cfg, preview)
        if "path" in e:
            e["path"] = replace_placeholders(e["path"], row, bindings, cfg, preview)
    copies_col = bindings.get("Copies", "Copies")
    if row is not None and row.get(copies_col) not in (None, ""):
        try:
            cfg["copies"] = max(1, int(float(row[copies_col])))
        except Exception:
            pass
    return cfg


def missing_fields(template_cfg, row):
    """Placeholder fields the label would print for this row that are empty in the data (Instant print guard).

    Only elements that survive their "show_if" are considered (a dropped element needs nothing), and a field that
    appears only in a "show_if" is optional by definition. Returns the field names in template order.
    """
    cfg = normalize_cfg(template_cfg)
    bindings = dict(cfg.get("data_bindings", {}))
    missing = []
    for e in cfg["elements"]:
        if not is_printed(e):
            continue                     # switched off for printing: its fields are not needed
        if not element_prints(cfg, e, row, bindings):
            continue
        for prop in ("text", "value", "path"):
            v = e.get(prop)
            if not isinstance(v, str):
                continue
            for m in PLACEHOLDER_RE.finditer(v):
                key = m.group(1).strip()
                if autofields.is_system(key) or autofields.prompt_value(cfg, key) is not None:
                    continue             # filled by the app or asked for when printing
                if not format_binding_value(key, resolve_row_value(row, bindings.get(key, key))).strip() and key not in missing:
                    missing.append(key)
    return missing
