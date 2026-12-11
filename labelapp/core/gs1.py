"""GS1-128: Application Identifier (AI) parsing, check digits, and the Code 128 data string with FNC1.

A GS1-128 value is kept in its human-readable form, e.g. "(01)09312345678907(17)261231(10)LOT1". It is encoded as
FNC1 + AI data, with an FNC1 separator after every variable-length field that is not the last one. reportlab writes
FNC1 as the character U+00F1, so the result feeds the existing Code 128 bar renderer unchanged.
"""
import re

FNC1 = "\xf1"

# AI -> (title, fixed data length or None for variable, max length, numeric only)
AIS = {
    "00": ("SSCC (mã kiện)", 18, 18, True),
    "01": ("GTIN (mã sản phẩm)", 14, 14, True),
    "02": ("GTIN hàng bên trong", 14, 14, True),
    "10": ("Số lô", None, 20, False),
    "11": ("Ngày sản xuất", 6, 6, True),
    "12": ("Ngày đến hạn thanh toán", 6, 6, True),
    "13": ("Ngày đóng gói", 6, 6, True),
    "15": ("Sử dụng tốt nhất trước", 6, 6, True),
    "16": ("Hạn bán", 6, 6, True),
    "17": ("Hạn sử dụng", 6, 6, True),
    "20": ("Biến thể", 2, 2, True),
    "21": ("Số serial", None, 20, False),
    "22": ("Biến thể người dùng", None, 20, False),
    "240": ("Mã bổ sung", None, 30, False),
    "241": ("Mã của khách hàng", None, 30, False),
    "30": ("Số lượng (biến)", None, 8, True),
    "37": ("Số lượng hàng bên trong", None, 8, True),
    "400": ("Số đơn hàng của khách", None, 30, False),
    "401": ("Số lô hàng vận chuyển", None, 30, False),
    "410": ("Giao tới (GLN)", 13, 13, True),
    "414": ("Địa điểm (GLN)", 13, 13, True),
    "420": ("Mã bưu chính giao tới", None, 20, False),
}
# Four-digit measure AIs (net weight, length, ...): 31nn..36nn with six digits of data.
MEASURE_PREFIXES = ("31", "32", "33", "34", "35", "36")

# What the builder offers first, in this order.
COMMON = ["01", "10", "17", "11", "21", "37", "00", "15", "3103"]

_FIELD_RE = re.compile(r"\((\d{2,4})\)([^()]*)")


def ai_info(ai):
    """(title, fixed length or None, max length, numeric only) for an AI, or None when unknown."""
    if ai in AIS:
        return AIS[ai]
    if len(ai) == 4 and ai[:2] in MEASURE_PREFIXES and ai[2:3].isdigit() and ai[3:].isdigit():
        names = {"310": "Khối lượng tịnh (kg)", "311": "Chiều dài (m)", "330": "Khối lượng tổng (kg)"}
        title = names.get(ai[:3], "Số đo")
        return (f"{title}, {ai[3]} số lẻ", 6, 6, True)
    return None


def check_digit(digits):
    """GS1 mod-10 check digit for a run of digits (GTIN, SSCC, GLN)."""
    total = 0
    for i, ch in enumerate(reversed(str(digits))):
        total += int(ch) * (3 if i % 2 == 0 else 1)
    return str((10 - total % 10) % 10)


def parse(text):
    """[(ai, data)] from "(01)…(10)…". Text outside brackets is ignored."""
    return [(m.group(1), m.group(2).strip()) for m in _FIELD_RE.finditer(str(text or ""))]


def _complete(ai, data):
    """GTIN/SSCC/GLN typed without the check digit get it added; a 13-digit EAN as AI 01 gets the leading 0 too."""
    info = ai_info(ai)
    if not info or not data.isdigit():
        return data
    fixed = info[1]
    if ai in ("01", "02", "00", "410", "414") and fixed and len(data) == fixed - 1:
        return data + check_digit(data)
    return data


def normalize(text):
    """Human-readable form with check digits completed: "(01)09312345678907(10)LOT1"."""
    return "".join(f"({ai}){_complete(ai, data)}" for ai, data in parse(text))


def human_text(text):
    return normalize(text) or str(text or "").strip()


def encode(text):
    """Code 128 data string: FNC1 + AI data, FNC1 between a variable field and the next one."""
    fields = [(ai, _complete(ai, data)) for ai, data in parse(text)]
    if not fields:
        return str(text or "").strip()
    out = FNC1
    for n, (ai, data) in enumerate(fields):
        out += ai + data
        info = ai_info(ai)
        if n < len(fields) - 1 and (info is None or info[1] is None):
            out += FNC1
    return out


def validate(text):
    """Problems a scanner or a receiving warehouse would reject, as short Vietnamese sentences (empty = valid)."""
    problems = []
    fields = parse(text)
    if not fields:
        return ["Chưa có trường nào. Thêm ít nhất một mã AI, ví dụ (01) GTIN."]
    seen = set()
    for ai, data in fields:
        info = ai_info(ai)
        if info is None:
            problems.append(f"({ai}) không phải mã AI thông dụng.")
            continue
        if ai in seen:
            problems.append(f"({ai}) bị lặp.")
        seen.add(ai)
        if "{{" in data:
            continue                          # filled from data or the counter at print time
        title, fixed, maxlen, numeric = info
        data = _complete(ai, data)
        if not data:
            problems.append(f"({ai}) {title}: chưa nhập.")
        elif numeric and not data.isdigit():
            problems.append(f"({ai}) {title}: chỉ được dùng chữ số.")
        elif fixed and len(data) != fixed:
            problems.append(f"({ai}) {title}: cần đúng {fixed} số (đang có {len(data)}).")
        elif maxlen and len(data) > maxlen:
            problems.append(f"({ai}) {title}: tối đa {maxlen} ký tự.")
        elif ai in ("01", "02", "00", "410", "414") and data[-1] != check_digit(data[:-1]):
            problems.append(f"({ai}) {title}: số kiểm tra cuối phải là {check_digit(data[:-1])}.")
        elif fixed == 6 and ai in ("11", "12", "13", "15", "16", "17"):
            mm, dd = int(data[2:4]), int(data[4:6])
            if not (1 <= mm <= 12 and 0 <= dd <= 31):
                problems.append(f"({ai}) {title}: ngày phải theo dạng YYMMDD.")
    return problems


def builder_fields(text):
    """Rows for the builder dialog: [{ai, title, data, fixed, numeric}]."""
    rows = []
    for ai, data in parse(text):
        info = ai_info(ai) or (f"AI {ai}", None, 30, False)
        rows.append({"ai": ai, "title": info[0], "data": data, "fixed": info[1] or 0, "maxlen": info[2],
                     "numeric": bool(info[3])})
    return rows


def catalog():
    """AIs for the builder's add menu, common ones first."""
    out = []
    for ai in COMMON + [a for a in AIS if a not in COMMON]:
        info = ai_info(ai)
        out.append({"ai": ai, "title": info[0], "fixed": info[1] or 0, "maxlen": info[2], "numeric": bool(info[3])})
    return out
