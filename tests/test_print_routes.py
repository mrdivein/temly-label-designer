"""Print route per printer (ZPL / Windows driver), and one driver job for a whole batch."""
import os

import pytest

from labelapp.core.models import normalize_cfg
from labelapp.services import print_service as ps
from tests.test_bridge import app, load_data, printer_log, wait_for  # noqa: F401  (fixtures)


@pytest.fixture
def driver_log(monkeypatch):
    """Page count of every PDF handed to the Windows driver."""
    import fitz
    sent = []

    def fake(path, printer):
        with fitz.open(path) as d:
            sent.append((printer, len(d)))
    monkeypatch.setattr(ps, "print_pdf_via_windows_driver", fake)
    return sent


def test_default_route_by_printer_name():
    assert ps.default_route("Godex G530") == ps.default_route("Xprinter XP-420B") == "zpl"
    assert ps.default_route("HP LaserJet M404") == ps.default_route("Microsoft Print to PDF") == "driver"


def test_driver_route_prints_every_copy_in_one_job(templates, driver_log, tmp_path):
    svc = ps.PrintService(session_dir=str(tmp_path))
    cfg = normalize_cfg(dict(templates["Product_Label_60x40.json"], copies=3))
    assert svc.print_cfg(cfg, "Any printer", route="driver")["mode"] == "driver"
    assert driver_log == [("Any printer", 3)]


def test_route_choice_is_remembered_per_printer(app, qapp):  # noqa: F811
    p = app.printing
    p.printer = "Xprinter"
    assert p.routeKind == "zpl"
    p.routeKind = "driver"
    p.printer = "Godex G530"
    assert p.routeKind == "zpl"
    p.printer = "Xprinter"
    assert p.routeKind == "driver" and app.workspace.get("qt_print_routes") == {"Xprinter": "driver"}
    p.printer = "Microsoft Print to PDF"
    p.routeKind = "zpl"                                          # a PDF printer can never take ZPL
    assert p.routeKind == "driver"


def _queue(app, printer):  # noqa: F811
    load_data(app)
    p = app.printing
    p.printer = printer
    p.routeKind = "driver"
    assert p.openQueue("all")
    finished, printed = [], []
    p.batchFinished.connect(finished.append)
    p.jobsPrinted.connect(lambda action, ids: printed.append(ids))
    return p, finished, printed


def test_batch_through_the_driver_is_one_job(app, driver_log, printer_log, qapp):  # noqa: F811
    p, finished, printed = _queue(app, "Laser")
    p.startQueue()
    wait_for(lambda: finished)
    assert driver_log == [("Laser", 3)] and not printer_log["raw"]      # qty 1 + qty 2
    assert "printed 2 rows" in finished[0] and printed == [[0, 1]]
    assert len(app.printing.service.history_rows) == 2


def test_cancelled_driver_batch_prints_and_logs_nothing(app, driver_log, qapp):  # noqa: F811
    p, finished, printed = _queue(app, "Laser")
    p.startQueue()
    p.cancelBatch()
    wait_for(lambda: finished)
    assert not driver_log and printed == [[]] and finished[0].endswith("Nothing was printed.")
    assert not app.printing.service.history_rows


def test_failed_driver_batch_reports_and_marks_nothing_printed(app, monkeypatch, qapp):  # noqa: F811
    def boom(path, printer):
        raise RuntimeError("no PDF handler")
    monkeypatch.setattr(ps, "print_pdf_via_windows_driver", boom)
    p, finished, printed = _queue(app, "Laser")
    errors = []
    p.error.connect(lambda t, m: errors.append(m))
    p.startQueue()
    wait_for(lambda: errors)
    assert errors == ["no PDF handler"] and printed == [[]] and not p.busy
