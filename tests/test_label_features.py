"""Serial counter, auto dates, print-time inputs, print conditions, GS1-128, alignment and smart guides."""
import datetime

import pytest

from labelapp.core import autofields, gs1
from labelapp.core.binding import bind_row_to_template, missing_fields
from labelapp.core.designer_geometry import element_outline, outline_bbox
from labelapp.core.editor import LabelEditor
from labelapp.core.label_engine import barcode_data, barcode_full_code, code128_modules
from labelapp.services.print_service import PrintService


def _cfg(*elements, **extra):
    cfg = {"width_mm": 60, "height_mm": 40, "elements": list(elements)}
    cfg.update(extra)
    return cfg


def _text(t, **kw):
    e = {"type": "text", "text": t, "x": 1, "y": 1, "w": 20, "h": 4}
    e.update(kw)
    return e


@pytest.fixture(autouse=True)
def fixed_clock():
    autofields.RUNTIME["now"] = datetime.datetime(2026, 12, 11, 9, 5)
    autofields.RUNTIME["inputs"] = {}
    yield
    autofields.RUNTIME["now"] = None
    autofields.RUNTIME["inputs"] = {}


def test_counter_formatting():
    cfg = _cfg(counter={"start": 5, "step": 2, "digits": 4})
    assert [autofields.format_counter(cfg, n) for n in (1, 2, 3)] == ["0005", "0007", "0009"]
    assert autofields.format_counter(_cfg(), 7) == "007"


def test_dates_and_shelf_life():
    cfg = _cfg(_text("NSX {{@NGAY}} HSD {{@HSD}} {{@GIO}}"), dates={"format": "dd/MM/yyyy", "shelf": 30})
    out = bind_row_to_template(cfg, {})
    assert out["elements"][0]["text"] == "NSX 11/12/2026 HSD 10/01/2027 09:05"
    months = _cfg(dates={"format": "MM/yyyy", "shelf": 18, "shelf_unit": "months"})
    assert autofields.date_value(months, "@HSD") == "06/2028"
    assert autofields.add_months(datetime.date(2026, 1, 31), 1) == datetime.date(2026, 2, 28)


def test_counter_stays_until_printed_and_numbers_each_label():
    cfg = _cfg(_text("Thùng {{@STT}}/{{@TONG}}", transform="title"), counter={"digits": 2})
    bound = bind_row_to_template(cfg, {"Copies": 3})
    assert "{{@Stt}}" in bound["elements"][0]["text"] and bound["copies"] == 3
    svc = PrintService(history_enabled=False)
    svc.begin_job(3)
    labels = svc.labels(bound)
    assert [l["elements"][0]["text"] for l in labels] == ["Thùng 01/3", "Thùng 02/3", "Thùng 03/3"]
    assert all(l["copies"] == 1 for l in labels)
    assert svc.labels(_cfg(_text("plain"), copies=4)) == [_cfg(_text("plain"), copies=4)]


def test_counter_continues_across_jobs(tmp_path, monkeypatch):
    monkeypatch.setenv("APPDATA", str(tmp_path))
    cfg = _cfg(_text("{{@STT}}"), counter={"mode": "continue", "digits": 1}, copies=2)
    svc = PrintService(history_enabled=False)
    for expected in (["1", "2"], ["3", "4"]):
        svc.begin_job(2, cfg, "carton.json")
        assert [l["elements"][0]["text"] for l in svc.labels(bind_row_to_template(cfg, {}))] == expected
        svc.end_job()
    autofields.reset_counter(cfg, "carton.json")
    assert autofields.continued_offset(cfg, "carton.json") == 0


def test_print_time_inputs_fill_fields_and_are_not_missing():
    cfg = _cfg(_text("Lô {{SoLo}}"), _text("{{Model}}"), prompts=[{"name": "SoLo", "label": "Số lô"}])
    assert bind_row_to_template(cfg, {"Model": "A1"}, preview=True)["elements"][0]["text"] == "Lô [Số lô]"
    autofields.RUNTIME["inputs"] = {"SoLo": "L2412"}
    assert bind_row_to_template(cfg, {"Model": "A1"})["elements"][0]["text"] == "Lô L2412"
    assert missing_fields(cfg, {"Model": ""}) == ["Model"]


@pytest.mark.parametrize("op,value,field_value,shown", [
    ("filled", "", "x", True), ("filled", "", "", False), ("empty", "", "", True),
    ("eq", "VN", "vn", True), ("ne", "VN", "VN", False), ("contains", "kính", "Mắt kính", True),
    ("gte", "10", "12", True), ("lte", "10", "12", False), ("gte", "10", "abc", False),
])
def test_conditions(op, value, field_value, shown):
    cfg = _cfg(_text("always"), _text("maybe", cond={"field": "Origin", "op": op, "value": value}))
    texts = [e["text"] for e in bind_row_to_template(cfg, {"Origin": field_value})["elements"]]
    assert ("maybe" in texts) is shown


def test_condition_keeps_element_visible_without_data_and_legacy_show_if():
    cfg = _cfg(_text("a", cond={"field": "Origin", "op": "eq", "value": "VN"}), _text("b", show_if="{{Origin}}"))
    assert len(bind_row_to_template(cfg, None)["elements"]) == 2
    assert [e["text"] for e in bind_row_to_template(cfg, {"Origin": ""})["elements"]] == []


def test_gs1_encoding_check_digits_and_validation():
    assert gs1.check_digit("0931234567890") == "7"
    text = "(01)0931234567890(17)261231(10)LOT1(21)55"
    assert gs1.normalize(text) == "(01)09312345678907(17)261231(10)LOT1(21)55"
    assert gs1.encode(text) == "\xf1" + "0109312345678907" + "17261231" + "10LOT1" + "\xf1" + "2155"
    assert gs1.validate(gs1.normalize(text)) == []
    assert any("số kiểm tra" in p for p in gs1.validate("(01)09312345678900"))
    assert any("YYMMDD" in p for p in gs1.validate("(17)261331"))
    assert gs1.validate("(10){{Lot}}") == []
    e = {"type": "barcode", "symbology": "gs1_128", "value": text}
    bars, total = code128_modules(barcode_data(e))
    assert bars and total > 100
    assert barcode_full_code(text, "gs1_128") == gs1.normalize(text)


def _boxes(ed, ids):
    return [outline_bbox(element_outline(ed.cfg, ed.elements[i])) for i in ids]


def test_align_right_bottom_and_distribute():
    els = [{"type": "rect", "x": x, "y": y, "w": w, "h": 4} for x, y, w in ((2, 1, 5), (10, 6, 8), (30, 3, 4))]
    ed = LabelEditor(_cfg(*els))
    ed.snap_mm = 0
    ed.set_selection({0, 1, 2}, 0)
    assert ed.align_selected("right") == "Aligned"
    assert {round(b[2], 3) for b in _boxes(ed, [0, 1, 2])} == {34.0}
    ed.undo()
    assert ed.align_selected("bottom") == "Aligned"
    assert {round(b[3], 3) for b in _boxes(ed, [0, 1, 2])} == {10.0}
    ed.undo()
    assert ed.align_selected("distribute_h") == "Distributed"
    b = sorted(_boxes(ed, [0, 1, 2]))
    assert b[1][0] - b[0][2] == pytest.approx(b[2][0] - b[1][2])
    assert b[0][0] == pytest.approx(2) and b[2][2] == pytest.approx(34)


def test_smart_guides_snap_to_other_elements_and_label_centre():
    ed = LabelEditor(_cfg({"type": "rect", "x": 5, "y": 5, "w": 10, "h": 4}, {"type": "rect", "x": 30, "y": 20, "w": 6, "h": 4}))
    ed.view_mm_per_px = 0.25                              # guides catch within 6 px = 1.5 mm
    assert ed.press(33, 22) == "move"
    ghost = ed.drag_ghost(33 - 24.7, 22)                 # left edge lands 0.3 mm from the other one's left edge
    assert ghost["guides"]
    ed.release(33 - 24.7, 22)
    assert ed.elements[1]["x"] == pytest.approx(5.0)
    ed.press(8, 7)
    ed.release(8 + 20.2, 7)                               # centre 30.2 -> label centre 30
    assert ed.elements[0]["x"] + 5 == pytest.approx(30.0)
    ed.smart_guides = False
    ed.press(26, 7)
    ed.release(26.33, 7)
    assert ed.elements[0]["x"] == pytest.approx(25.3)
