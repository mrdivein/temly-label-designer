"""Saved data sources (name, remove, reopen), JSON data and the Windows printer windows."""
import json

import pytest

from labelapp.services import printer_service, settings_service as st
from labelapp.services.datasource_service import read_json_tables
from tests.test_bridge import XLSX, app, wait_for  # noqa: F401  (fixture)


def _write(tmp_path, data, name="data.json"):
    p = tmp_path / name
    p.write_text(data if isinstance(data, str) else json.dumps(data, ensure_ascii=False), encoding="utf-8")
    return str(p)


def test_json_shapes(tmp_path):
    rows = [{"Model": "A", "size": {"w": 5}, "tags": ["x", "y"]}, {"Model": "B", "Price": 10}]
    headers, out = read_json_tables(_write(tmp_path, rows))[""]
    assert headers == ["Model", "size.w", "tags", "Price"]
    assert out[0] == {"Model": "A", "size.w": 5, "tags": "x, y", "Price": None} and out[1]["Price"] == 10
    assert read_json_tables(_write(tmp_path, [["Model", "Price"], ["A", 1]]))[""] == (["Model", "Price"], [{"Model": "A", "Price": 1}])
    assert list(read_json_tables(_write(tmp_path, {"count": 2, "items": rows, "shops": [{"n": 1}]}))) == ["items", "shops"]
    assert len(read_json_tables(_write(tmp_path, {"sku1": {"Model": "A"}, "sku2": {"Model": "B"}}))[""][1]) == 2
    assert len(read_json_tables(_write(tmp_path, '{"Model": "A"}\n{"Model": "B"}\n', "x.jsonl"))[""][1]) == 2


@pytest.mark.parametrize("data, text", [("{nope", "not valid"), ([], "No data rows"), ("5", "No data rows"),
                                        ({"width_mm": 50, "elements": [{"type": "text"}]}, "label template")])
def test_json_that_is_not_data_is_refused(tmp_path, data, text):
    with pytest.raises(RuntimeError, match=text):
        read_json_tables(_write(tmp_path, data))


def test_json_fills_the_label_and_comes_back_after_restart(app, tmp_path, qapp):  # noqa: F811
    from labelapp.bridge.app_bridge import AppBridge
    path = _write(tmp_path, {"shirts": [{"Model": "S1", "Barcode": "012345678905"}], "hats": [{"Model": "H1"}, {"Model": "H2"}]})
    app.data.loadJson(path)
    wait_for(lambda: app.data.rowCount == 1)
    app.data.selectSheet("hats")
    wait_for(lambda: app.data.rowCount == 2)
    assert app.data.current_row_dict()["Model"] == "H1"
    again = AppBridge()
    again.data.restore_last()
    wait_for(lambda: again.data.rowCount == 2)
    assert again.data.sheet == "hats"


def test_rename_and_remove_sources(app, qapp):  # noqa: F811
    d = app.data
    st.remember_google_source("https://docs.google.com/spreadsheets/d/abcdefghijklmnopqrstuvwxyz/edit", "LABEL DATA")
    d.loadExcel(XLSX)
    wait_for(lambda: d.hasData)
    excel, google = sorted(d.sources, key=lambda s: s["kind"])
    assert excel["active"] and not google["active"]
    d.renameSource(google["id"], "Tem sự kiện")
    d.renameSource(excel["id"], "Tem mẫu")
    assert {s["name"] for s in d.sources} == {"Tem sự kiện", "Tem mẫu"} and d.sourceLabel.startswith("Tem mẫu")
    d.reload()
    wait_for(lambda: not d.loading)
    assert d.sourceLabel.startswith("Tem mẫu")                    # the name survives a reload
    d.removeSource(google["id"])
    assert [s["name"] for s in d.sources] == ["Tem mẫu"] and d.hasData
    d.removeSource(excel["id"])                                   # the one in use: closed, not reopened next time
    assert not d.sources and not d.hasData and not d._load_last()
    import os
    assert os.path.exists(XLSX)


def test_editing_a_google_source_replaces_it(app, monkeypatch, qapp):  # noqa: F811
    from labelapp.bridge import data_controller as dc
    monkeypatch.setattr(dc, "fetch_google_sheet_rows", lambda url, tab: (["Model"], [{"Model": tab}]))
    url = "https://docs.google.com/spreadsheets/d/abcdefghijklmnopqrstuvwxyz/edit"
    old = st.google_source_id(url, "OLD")
    app.data.loadGoogle(url, "OLD", "Tem")
    wait_for(lambda: app.data.hasData)
    app.data.loadGoogle(url, "NEW", "Tem", old)
    wait_for(lambda: app.data.current_row_dict() == {"Model": "NEW"})
    assert [(s["name"], s["tab"], s["active"]) for s in app.data.sources] == [("Tem", "NEW", True)]


def test_sources_file_of_older_versions_is_read():
    with open(st.sources_path(), "w", encoding="utf-8") as f:
        json.dump({"sheets": [{"url": "https://docs.google.com/spreadsheets/d/abcdefghijklmnopqrstuvwxyz", "tab": "T", "name": "N"}],
                   "excel": [XLSX, "C:/gone.xlsx"]}, f)
    assert [(s["kind"], s["name"], s["missing"]) for s in st.list_sources()] == [
        ("google", "N", False), ("excel", "Example_Label_Data.xlsx", False), ("excel", "gone.xlsx", True)]


def test_windows_printer_windows(monkeypatch):
    import subprocess
    calls = []
    monkeypatch.setattr(subprocess, "Popen", calls.append)
    with pytest.raises(RuntimeError):
        monkeypatch.setattr(printer_service.os, "name", "posix")
        printer_service.open_printer_window("queue", "Godex EZ530+")
    monkeypatch.setattr(printer_service.os, "name", "nt")
    printer_service.open_printer_window("properties", "Godex EZ530+")
    monkeypatch.undo()
    assert calls == [["rundll32.exe", "printui.dll,PrintUIEntry", "/p", "/n", "Godex EZ530+"]]
