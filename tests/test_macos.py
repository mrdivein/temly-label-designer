"""What differs on macOS: printing through CUPS, fonts, and the app replacing itself from a .dmg."""
import os
import subprocess
import sys

import pytest

from labelapp.services import cups, printer_service, update_service as us


@pytest.fixture
def tools(monkeypatch):
    """Stands in for the CUPS command line tools: records the calls and answers with `out[command]`."""
    calls, out = [], {}

    def run(cmd, input=None, **kw):
        calls.append((cmd, input))
        code, text = out.get(cmd[0], (0, ""))
        return subprocess.CompletedProcess(cmd, code, text.encode(), b"" if code == 0 else text.encode())
    monkeypatch.setattr(cups.subprocess, "run", run)
    monkeypatch.setattr(printer_service.os, "name", "posix")
    return calls, out


def test_printers_and_jobs_go_through_cups(tools):
    calls, out = tools
    out["lpstat"] = (0, "Godex_EZ530_\nHP_LaserJet\n")
    assert printer_service.enum_printers() == ["Godex_EZ530_", "HP_LaserJet"]
    printer_service.raw_print("Godex_EZ530_", b"^XA^XZ")
    assert calls[-1] == (["lp", "-d", "Godex_EZ530_", "-o", "raw", "-t", "Temly"], b"^XA^XZ")
    printer_service.print_pdf_via_driver("/tmp/a.pdf", "HP_LaserJet")
    assert calls[-1][0][:3] == ["lp", "-d", "HP_LaserJet"] and calls[-1][0][-1] == "/tmp/a.pdf"


def test_no_printer_and_a_refused_job(tools):
    _, out = tools
    out["lpstat"] = (1, "lpstat: No destinations added.")
    assert printer_service.enum_printers() == []
    out["lp"] = (1, "lp: The printer or class does not exist.")
    with pytest.raises(RuntimeError, match="does not exist"):
        printer_service.raw_print("gone", b"x")


def test_printer_info(tools):
    _, out = tools
    out["lpoptions"] = (0, "device-uri=usb://GODEX/EZ530 printer-info='Godex EZ530+' printer-make-and-model='GoDEX EZ530' printer-state=5\n")
    i = printer_service.printer_info("Godex_EZ530_")
    assert (i["name"], i["driver"], i["port"]) == ("Godex EZ530+", "GoDEX EZ530", "usb://GODEX/EZ530")
    assert printer_service.status_text(i["status"]) == "Paused"


def test_mac_manifest_and_where_the_app_can_replace_itself(monkeypatch, tmp_path):
    monkeypatch.setattr(us.sys, "platform", "darwin")
    monkeypatch.setattr(us.platform, "machine", lambda: "arm64")
    assert us.manifest_url("o/r").endswith("/latest-mac-arm64.json")
    app = tmp_path / "Temly.app"
    app.mkdir()
    assert us.mac_app_replaceable(str(app))
    assert not us.mac_app_replaceable("/Volumes/Temly/Temly.app")
    assert not us.mac_app_replaceable(str(tmp_path))


@pytest.mark.skipif(sys.platform != "darwin", reason="needs macOS")
def test_fonts_are_found_on_a_mac():
    from labelapp.core.label_engine import find_font
    names = {os.path.basename(find_font(f, b)) for f in ("Arial", "Tahoma", "Verdana") for b in (False, True)}
    assert len(names) == 6
    assert find_font("Segoe UI") == find_font("Arial")


@pytest.mark.skipif(sys.platform != "darwin", reason="needs macOS")
def test_update_from_a_dmg_replaces_the_app(tmp_path):
    def make(folder, text):
        (folder / "Temly.app").mkdir(parents=True)
        (folder / "Temly.app" / "v.txt").write_text(text)
    make(tmp_path / "new", "2")
    make(tmp_path / "Applications", "1")
    app = tmp_path / "Applications" / "Temly.app"
    dmg = str(tmp_path / "t.dmg")
    subprocess.run(["hdiutil", "create", "-srcfolder", str(tmp_path / "new"), "-format", "UDZO", "-quiet", dmg], check=True)
    (tmp_path / "bad.dmg").write_text("not a disk image")
    gone = subprocess.Popen(["true"])
    gone.wait()
    subprocess.run(us.mac_install_command(str(tmp_path / "bad.dmg"), str(app), gone.pid, relaunch=False))
    assert (app / "v.txt").read_text() == "1"                    # a bad file leaves the installed app alone
    subprocess.run(us.mac_install_command(dmg, str(app), gone.pid, relaunch=False))
    assert (app / "v.txt").read_text() == "2"
    assert os.listdir(tmp_path / "Applications") == ["Temly.app"]
