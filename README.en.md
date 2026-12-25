<img src="docs/logo.svg" width="72" alt="Temly logo">

# Temly

[Tiếng Việt](README.md) | English

A free label designer for Windows and macOS. Draw a label once, connect it to an Excel file, a JSON file or a Google Sheet, and print one label per row.

[Download the latest installer](https://github.com/mrdivein/temly-label-designer/releases/latest) (Windows 10 and 11)

![A 56 × 83 mm hang tag open in Temly, filled from an Excel file](docs/screenshot-en.png)

## What it does

**Label design.** Drag text, barcodes, QR codes, logos, boxes and lines onto the label. All sizes are in millimetres. Barcode types: Code 128, GS1-128, EAN-13, EAN-8, UPC-A, Code 39 and ITF.

**Data from Excel, Google Sheets or JSON.** Type `{{ColumnName}}` where a value should go, for example `{{Price}}`. Print the current row, a few selected rows or the whole sheet. With a scanner, scan a barcode to find its row and print it. Temly keeps the sources you have opened; rename or remove them in **Data > Manage data sources**.

**Serial numbers, print dates, expiry dates.** Temly fills these in as it prints. For a batch number or a shift, set up a question that is asked when you press Print.

**Fold-over tags.** Everything below the fold line prints rotated 180°, so the folded tag reads correctly on both sides.

**Printer calibration.** Print the calibration grid, measure it with a ruler and enter the numbers to correct the error. Each printer keeps its own profile.

There are 48 templates to start from: product, price, shipping, warehouse, eyewear, food, cosmetics and a few other groups.

## Bundled templates

Four templates, filled with the made-up data in [Example_Label_Data.xlsx](Example_Label_Data.xlsx):

![Carton label 100 × 50, product label 60 × 40, hang tag 56 × 83 and fold-over tag 50 × 68 mm](docs/examples.png)

Shipping, seal and retail symbols are under **Symbols**:

![Built-in symbols: fragile, this way up, keep dry, QC passed and others](docs/symbols.png)

## Printers

- Label printers that understand ZPL, such as Zebra: press **Print**. Temly sends the label image directly, at the printer's own DPI.
- Printers that do not understand ZPL, including laser and inkjet: choose **Print method: Printer driver** in the print dialog. Temly remembers the choice for each printer.
- Not sure whether yours understands ZPL? Print a single test label first.
- The gear button next to the printer name opens the Windows properties, queue and preferences windows for that printer. On a Mac it opens the print queue and the printer settings.

## Install on Windows

1. Download `Temly-Setup-<version>.exe` from [Releases](https://github.com/mrdivein/temly-label-designer/releases/latest).
2. Run it. Admin rights are not needed.

The installer is not code-signed, so Windows SmartScreen may show a warning.

Temly downloads new versions by itself and installs them when you press restart or close the app. Templates and printer profiles are kept in `%APPDATA%\Temly`; updating or uninstalling does not delete them. If you use Label Printer, Temly's old name, install over it and your data is carried across.

## Install on a Mac

Needs macOS 14.4 or later.

1. Download the `.dmg` from [Releases](https://github.com/mrdivein/temly-label-designer/releases/latest): `mac-arm64` for Apple chips (M1 and later), `mac-x86_64` for Intel.
2. Open it and drag **Temly** to **Applications**.
3. Temly is not signed with Apple, so macOS blocks it the first time. Go to **System Settings > Privacy & Security**, scroll down and press **Open Anyway**. This is needed once.
4. Add the label printer in **System Settings > Printers & Scanners** with the manufacturer's driver.

Your data is kept in `~/Library/Application Support/Temly`.

## Google Sheets

Temly reads a sheet through its link, so the sheet must be shared with "Anyone with the link". If the data should not be reachable that way, download it as an Excel file and open that.

## Run from source

Needs Python 3.12.

```bash
pip install -r requirements.txt
python -m labelapp
```

Tests and the release process are described in [CONTRIBUTING.md](CONTRIBUTING.md). Found a bug or missing something? Open an [issue](https://github.com/mrdivein/temly-label-designer/issues).
