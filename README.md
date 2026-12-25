<img src="docs/logo.svg" width="72" alt="Logo Temly">

# Temly

Tiếng Việt | [English](README.en.md)

Phần mềm thiết kế và in tem nhãn trên Windows và macOS, miễn phí. Bạn vẽ mẫu tem một lần, nối với file Excel, JSON hoặc Google Sheet, rồi in mỗi dòng dữ liệu thành một tem.

[Tải bản cài đặt mới nhất](https://github.com/mrdivein/temly-label-designer/releases/latest) (Windows 10 và 11)

![Mẫu hang tag 56 × 83 mm đang mở trong Temly, dữ liệu lấy từ file Excel](docs/screenshot.png)

## Làm được gì

**Vẽ tem.** Kéo thả chữ, mã vạch, mã QR, logo, khung và đường kẻ. Mọi kích thước tính bằng mm. Mã vạch có Code 128, GS1-128, EAN-13, EAN-8, UPC-A, Code 39 và ITF.

**Lấy dữ liệu từ Excel, Google Sheet, JSON.** Gõ `{{TênCột}}` vào chỗ cần điền, ví dụ `{{Price}}`. In dòng đang xem, vài dòng đã chọn hoặc cả bảng. Có máy quét thì quét mã vạch để tìm đúng dòng rồi in. Các nguồn đã mở được lưu lại; đổi tên hoặc xoá chúng trong **Dữ liệu > Quản lý bộ dữ liệu**.

**Số thứ tự, ngày in, hạn dùng.** Temly tự điền khi in. Số lô hay ca làm thì đặt thành câu hỏi để nhập lúc bấm in.

**Tem gập hai mặt.** Phần dưới đường gập được in xoay 180°, gập lại thành hang tag đọc được cả hai mặt.

**Canh máy in.** In lưới hiệu chỉnh, đo bằng thước rồi nhập số đo để bù phần lệch. Mỗi máy in lưu một hồ sơ riêng.

Có sẵn 48 mẫu để sửa lại: tem sản phẩm, tem giá, tem vận chuyển, tem kho, tem kính mắt, thực phẩm, mỹ phẩm và vài nhóm khác.

## Mẫu đi kèm

Bốn mẫu điền bằng dữ liệu giả trong [Example_Label_Data.xlsx](Example_Label_Data.xlsx):

![Tem thùng 100 × 50, tem sản phẩm 60 × 40, hang tag 56 × 83 và hang tag gập 50 × 68 mm](docs/examples.png)

Ký hiệu vận chuyển, niêm phong và bán hàng có sẵn trong mục **Biểu tượng**:

![Các ký hiệu có sẵn: dễ vỡ, hướng lên, tránh ẩm, QC đạt và các ký hiệu khác](docs/symbols.png)

## Máy in

- Máy in tem hiểu lệnh ZPL, ví dụ Zebra: bấm **In tem**. Temly gửi thẳng ảnh tem theo đúng DPI của máy.
- Máy không hiểu ZPL, kể cả máy laser và máy phun: chọn **Cách in: Driver máy in** trong hộp thoại in. Temly nhớ lựa chọn này cho từng máy.
- Không chắc máy của mình có hiểu ZPL không thì in thử một tem trước.
- Nút bánh răng cạnh tên máy in mở thẳng cửa sổ thuộc tính, hàng đợi và tuỳ chọn in của Windows. Trên Mac, nút này mở hàng đợi in và cài đặt máy in.

## Cài đặt trên Windows

1. Tải `Temly-Setup-<phiên bản>.exe` ở [trang Releases](https://github.com/mrdivein/temly-label-designer/releases/latest).
2. Chạy file vừa tải. Không cần quyền quản trị.

Bộ cài chưa có chữ ký số nên Windows SmartScreen có thể hiện cảnh báo.

Temly tự tải bản mới, rồi cài khi bạn bấm khởi động lại hoặc khi bạn thoát chương trình. Mẫu tem và hồ sơ máy in nằm trong `%APPDATA%\Temly`, cập nhật hay gỡ cài đặt đều không xóa. Nếu bạn đang dùng Label Printer (tên cũ của Temly), cứ cài đè, dữ liệu được chuyển sang.

## Cài đặt trên Mac

Cần macOS 14.4 trở lên.

1. Tải file `.dmg` ở [trang Releases](https://github.com/mrdivein/temly-label-designer/releases/latest): `mac-arm64` cho máy chip Apple (M1 trở lên), `mac-x86_64` cho máy chip Intel.
2. Mở file, kéo **Temly** vào **Applications**.
3. Temly chưa có chữ ký Apple nên lần mở đầu tiên macOS sẽ chặn. Vào **System Settings > Privacy & Security**, kéo xuống và bấm **Open Anyway**. Chỉ cần làm một lần.
4. Thêm máy in tem trong **System Settings > Printers & Scanners** bằng driver của hãng máy in.

Dữ liệu nằm trong `~/Library/Application Support/Temly`.

## Google Sheet

Temly đọc Google Sheet qua link, nên sheet phải được chia sẻ ở chế độ "Bất kỳ ai có đường liên kết". Dữ liệu không muốn để lộ qua link thì tải về thành file Excel rồi mở.

## Chạy từ mã nguồn

Cần Python 3.12.

```bash
pip install -r requirements.txt
python -m labelapp
```

Cách chạy test và phát hành nằm trong [CONTRIBUTING.md](CONTRIBUTING.md). Gặp lỗi hoặc thiếu gì thì mở [issue](https://github.com/mrdivein/temly-label-designer/issues).
