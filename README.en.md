<img src="docs/logo.svg" width="72" alt="Temly logo">

# Temly

[Tiếng Việt](README.md) | English

A free app for designing and printing labels from Excel, JSON or Google Sheets. Runs on Windows and macOS.

[Download Temly](https://github.com/mrdivein/temly-label-designer/releases/latest)

![A 56 × 83 mm hang tag open in Temly](docs/screenshot-en.png)

## Features

- Drag and drop text, barcodes, QR codes, logos, boxes and lines. Sizes in mm.
- Barcodes: Code 128, GS1-128, EAN-13, EAN-8, UPC-A, Code 39, ITF.
- Insert data with `{{ColumnName}}`, for example `{{Price}}`. Print one row, several or all.
- Scan a barcode to find its row and print it.
- Automatic serial numbers, print dates and expiry dates. Batch or shift entered at print time.
- Fold-over tags.
- Offset correction per printer.
- 48 templates.

![Carton label 100 × 50, product label 60 × 40, hang tag 56 × 83 and fold-over tag 50 × 68 mm, with made-up data](docs/examples.png)

![Built-in symbols: fragile, this way up, keep dry, QC passed and others](docs/symbols.png)

## Printers

| Printer | Print method |
|---|---|
| Label printers that use ZPL (Zebra...) | ZPL |
| Laser, inkjet, label printers without ZPL | Printer driver |

Choose the method in the print dialog. If you are not sure about ZPL, print one test label.

## Install on Windows

Download and run `Temly-Setup-<version>.exe` from [Releases](https://github.com/mrdivein/temly-label-designer/releases/latest). The installer is not signed, so SmartScreen may show a warning.

Using Label Printer (the old name)? Install over it; your data is kept.

## Install on a Mac

Needs macOS 14.4 or later.

1. Download the `.dmg` from [Releases](https://github.com/mrdivein/temly-label-designer/releases/latest): `arm64` for Apple chips, `x86_64` for Intel.
2. Drag **Temly** to **Applications**.
3. macOS blocks the first launch because the app is not signed with Apple. Go to **System Settings > Privacy & Security** and press **Open Anyway**.
4. Install the manufacturer's driver and add the printer in **Printers & Scanners**.

## Data

- Templates and settings are in `%APPDATA%\Temly` (Windows) or `~/Library/Application Support/Temly` (Mac). Updating or removing the app does not delete them.
- A Google Sheet must be shared with "Anyone with the link". Keep private data in an Excel file.

## Run from source

Needs Python 3.12.

```bash
pip install -r requirements.txt
python -m labelapp
```

Tests and releases: [CONTRIBUTING.md](CONTRIBUTING.md). Bugs: [Issues](https://github.com/mrdivein/temly-label-designer/issues).
