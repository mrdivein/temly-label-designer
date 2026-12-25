# PyInstaller spec for the Qt Quick / QML build.   Build on Windows:
#     pip install pyinstaller
#     pyinstaller packaging_qt.spec
# Output: dist/Temly/Temly.exe   (one-folder build; installer/temly.iss turns it into the setup)
# On macOS: dist/Temly.app       (installer/make_dmg.sh turns it into the disk image)
import re
import sys

from PyInstaller.utils.hooks import collect_data_files, collect_submodules

datas = [
    ("labelapp/ui/qml", "labelapp/ui/qml"),        # QML sources (components, panels, dialogs, theme)
    ("labelapp/ui/resources", "labelapp/ui/resources"),
    ("templates", "templates"),                    # seeded into %APPDATA%\Temly\templates when missing (never overwrites)
]
datas += collect_data_files("reportlab")           # reportlab fonts/resources
mac = sys.platform == "darwin"
icon = "labelapp/ui/resources/app.png" if mac else "labelapp/ui/resources/app.ico"
hidden = ([] if mac else ["win32print", "win32api"]) + ["fitz", "barcode.codex", "barcode.ean", "barcode.isxn", "barcode.upc", "barcode.itf"]
# reportlab.graphics.barcode loads its symbologies through exec() on package import: PyInstaller cannot see them,
# and one missing module breaks every Code128/QR preview, print and PDF.
hidden += collect_submodules("reportlab.graphics.barcode")

a = Analysis(["labelapp/__main__.py"], pathex=["."], datas=datas, hiddenimports=hidden,
             excludes=["tkinter", "PySide6.QtWebEngineCore", "PySide6.QtWebEngineWidgets", "PySide6.Qt3DCore"])
pyz = PYZ(a.pure)
exe = EXE(pyz, a.scripts, [], exclude_binaries=True, name="Temly", console=False, icon=icon)
coll = COLLECT(exe, a.binaries, a.datas, name="Temly")
if mac:
    version = re.search(r'__version__\s*=\s*"([^"]+)"', open("labelapp/version.py", encoding="utf-8").read()).group(1)
    app = BUNDLE(coll, name="Temly.app", icon=icon, bundle_identifier="com.temly.labeldesigner", version=version,
                 info_plist={"NSHighResolutionCapable": True, "CFBundleDisplayName": "Temly"})
