"""Printing through CUPS (macOS; also works on Linux), with the system's own command line tools.

macOS no longer accepts "raw" queues, but any queue that has a driver passes a job sent with ``-o raw`` through
unchanged, which is what ZPL needs. The queue names are the ones the system prints with, e.g. "Godex_EZ530_".
"""
import os
import shlex
import subprocess
import sys

SETTINGS_URL = "x-apple.systempreferences:com.apple.Print-Scan-Settings.extension"


def _run(cmd, data=None):
    """Output of a CUPS command. Its own error text becomes the exception."""
    env = dict(os.environ, LC_ALL="C")
    try:
        p = subprocess.run(cmd, input=data, stdout=subprocess.PIPE, stderr=subprocess.PIPE, env=env, timeout=60)
    except FileNotFoundError:
        raise RuntimeError("The printing system (CUPS) was not found on this computer.")
    except subprocess.TimeoutExpired:
        raise RuntimeError("The printing system did not answer.")
    if p.returncode != 0:
        raise RuntimeError(p.stderr.decode("utf-8", "replace").strip() or f"{cmd[0]} failed ({p.returncode})")
    return p.stdout.decode("utf-8", "replace")


def printers():
    try:
        return [line.strip() for line in _run(["lpstat", "-e"]).splitlines() if line.strip()]
    except RuntimeError:                       # also the answer when no printer has been added
        return []


def print_raw(printer, data):
    _run(["lp", "-d", printer, "-o", "raw", "-t", "Temly"], data)


def print_pdf(path, printer):
    """Print a PDF at its real size, on the paper set up for the printer."""
    _run(["lp", "-d", printer, "-o", "print-scaling=none", "-t", "Temly", path])


def options(printer):
    """What the system knows about a printer: {"printer-info": ..., "device-uri": ..., "printer-state": ...}."""
    out = {}
    for part in shlex.split(_run(["lpoptions", "-p", printer])):
        key, sep, value = part.partition("=")
        if sep:
            out[key] = value
    return out


def info(printer):
    o = options(printer)
    # printer-state 3 idle, 4 printing, 5 stopped, as the Windows status bits the app already words
    status = {"4": 0x400, "5": 0x1}.get(o.get("printer-state"), 0)
    return {"name": o.get("printer-info") or printer, "driver": o.get("printer-make-and-model", ""),
            "port": o.get("device-uri", ""), "status": status}


def open_window(what, printer=""):
    """macOS: the queue window of a printer ("queue"), or the printer settings for anything else."""
    if sys.platform != "darwin":
        raise RuntimeError("Only available on Windows and macOS.")
    if what == "queue":
        name = options(printer).get("printer-info") or printer
        folder = os.path.expanduser("~/Library/Printers")
        for app in (os.path.join(folder, name + ".app"), os.path.join(folder, printer + ".app")):
            if os.path.isdir(app):
                _run(["open", app])
                return
    _run(["open", SETTINGS_URL])
