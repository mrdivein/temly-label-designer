<img src="docs/logo.svg" width="72" alt="Logo Temly">

# Temly

Tiếng Việt | [English](README.en.md)

Phần mềm miễn phí để thiết kế và in tem nhãn từ Excel, JSON hoặc Google Sheet. Chạy trên Windows và macOS.

[Tải Temly](https://github.com/mrdivein/temly-label-designer/releases/latest)

![Mẫu hang tag 56 × 83 mm đang mở trong Temly](docs/screenshot.png)

## Tính năng

- Kéo thả chữ, mã vạch, mã QR, logo, khung, đường kẻ. Đơn vị mm.
- Mã vạch: Code 128, GS1-128, EAN-13, EAN-8, UPC-A, Code 39, ITF.
- Chèn dữ liệu bằng `{{TênCột}}`, ví dụ `{{Price}}`. In một dòng, vài dòng hoặc cả bảng.
- Quét mã vạch để tìm dòng và in.
- Số thứ tự, ngày in, hạn dùng tự động. Số lô, ca làm nhập lúc in.
- Tem gập hai mặt.
- Bù lệch riêng cho từng máy in.
- 48 mẫu có sẵn.

![Tem thùng 100 × 50, tem sản phẩm 60 × 40, hang tag 56 × 83 và hang tag gập 50 × 68 mm, điền dữ liệu giả](docs/examples.png)

![Ký hiệu có sẵn: dễ vỡ, hướng lên, tránh ẩm, QC đạt và các ký hiệu khác](docs/symbols.png)

## Máy in

| Loại máy | Cách in |
|---|---|
| Máy in tem dùng ZPL (Zebra...) | ZPL |
| Máy laser, máy phun, máy in tem không dùng ZPL | Driver máy in |

Chọn cách in trong hộp thoại in. Chưa rõ máy có dùng ZPL không thì in thử một tem.

## Cài trên Windows

Tải và chạy `Temly-Setup-<phiên bản>.exe` từ [Releases](https://github.com/mrdivein/temly-label-designer/releases/latest). Bộ cài chưa có chữ ký số nên SmartScreen có thể cảnh báo.

Đang dùng Label Printer (tên cũ) thì cài đè, dữ liệu được giữ lại.

## Cài trên Mac

Cần macOS 14.4 trở lên.

1. Tải file `.dmg` từ [Releases](https://github.com/mrdivein/temly-label-designer/releases/latest): `arm64` cho chip Apple, `x86_64` cho chip Intel.
2. Kéo **Temly** vào **Applications**.
3. Lần đầu mở, macOS sẽ chặn vì app chưa có chữ ký Apple. Vào **System Settings > Privacy & Security**, bấm **Open Anyway**.
4. Cài driver của hãng và thêm máy in trong **Printers & Scanners**.

## Dữ liệu

- Mẫu tem và cài đặt nằm ở `%APPDATA%\Temly` (Windows) hoặc `~/Library/Application Support/Temly` (Mac). Cập nhật hay gỡ app không xóa.
- Google Sheet phải bật chia sẻ "Bất kỳ ai có đường liên kết". Dữ liệu cần giữ kín thì dùng file Excel.

## Chạy từ mã nguồn

Cần Python 3.12.

```bash
pip install -r requirements.txt
python -m labelapp
```

Test và phát hành: [CONTRIBUTING.md](CONTRIBUTING.md). Báo lỗi: [Issues](https://github.com/mrdivein/temly-label-designer/issues).
