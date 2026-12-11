import QtQuick
import QtQuick.Controls.Basic as C
import QtQuick.Layouts
import "../theme"
import "../components"

// Tool bar (second row of the header): insert tools · history · text formatting · arrange the selection.
// Insert captions show when the window is wide; narrower windows keep the icons with tooltips.
Toolbar {
    id: bar
    implicitHeight: Theme.toolBarH
    color: Theme.surface
    readonly property bool roomy: width >= 1460

    signal addFieldRequested()
    signal addImageRequested()
    signal addTextRequested()
    signal showSymbols()
    signal editTextRequested(int index)

    readonly property int sel: Doc.selectionCount
    readonly property int selFirst: sel > 0 ? Doc.selection[0] : -1
    readonly property bool selText: sel === 1 && Doc.elementType(selFirst) === "text"
    readonly property bool editable: sel > 0 && !Doc.selectionLocked

    // ---------------------------------------------------------------- insert
    ToolButton2 {
        text: qsTr("Chữ"); iconName: "text"; showLabel: bar.roomy; dropDown: true
        tip: qsTr("Thêm chữ: tiêu đề, phụ đề, nội dung")
        onClicked: textMenu.popup(0, height + 4)
        AppMenu {
            id: textMenu
            AppMenuItem { text: qsTr("Tiêu đề"); onTriggered: Doc.addTextStyled(qsTr("Tiêu đề"), 10, true, 40, 6) }
            AppMenuItem { text: qsTr("Phụ đề"); onTriggered: Doc.addTextStyled(qsTr("Phụ đề"), 7, true, 35, 4.5) }
            AppMenuItem { text: qsTr("Nội dung"); onTriggered: Doc.addTextStyled(qsTr("Nội dung"), 5, false, 30, 3.5) }
            AppMenuSeparator {}
            AppMenuItem { text: qsTr("Chữ tuỳ ý…"); onTriggered: bar.addTextRequested() }
        }
    }
    ToolButton2 { text: qsTr("Trường dữ liệu"); iconName: "field"; showLabel: bar.roomy; tint: Theme.data; enabled: Data.hasData
        tip: Data.hasData ? qsTr("Chèn cột {{ }} từ Excel / Google Sheet") : qsTr("Mở Excel hoặc Google Sheet ở mục Dữ liệu trước")
        onClicked: bar.addFieldRequested() }
    ToolButton2 { text: qsTr("Mã vạch"); iconName: "barcode"; showLabel: bar.roomy
        tip: qsTr("Code 128 / EAN-13 / UPC… (đổi loại ở bảng bên phải)"); onClicked: Doc.addSpecial("barcode") }
    ToolButton2 { text: qsTr("Mã QR"); iconName: "qr"; showLabel: bar.roomy; tip: qsTr("Mã QR"); onClicked: Doc.addSpecial("qr") }
    ToolButton2 { text: qsTr("Ảnh / logo"); iconName: "image"; showLabel: bar.roomy; tip: qsTr("Ảnh / logo"); onClicked: bar.addImageRequested() }
    ToolButton2 {
        text: qsTr("Hình"); iconName: "shapes"; showLabel: bar.roomy; dropDown: true
        tip: qsTr("Hình & đường kẻ")
        onClicked: shapeMenu.popup(0, height + 4)
        AppMenu {
            id: shapeMenu
            AppMenuItem { text: qsTr("Đường kẻ"); onTriggered: Doc.addShape("line") }
            AppMenuItem { text: qsTr("Khung"); onTriggered: Doc.addShape("box") }
            AppMenuItem { text: qsTr("Khối tô"); onTriggered: Doc.addShape("fill_box") }
            AppMenuItem { text: qsTr("Elip / tròn"); onTriggered: Doc.addShape("ellipse") }
            AppMenuSeparator {}
            AppMenuItem { text: qsTr("Đường gập"); onTriggered: Doc.ensureFoldLine() }
            AppMenuItem { text: qsTr("Vùng in"); onTriggered: Doc.showVirtualArea() }
        }
    }
    ToolButton2 { text: qsTr("Biểu tượng"); iconName: "symbol"; showLabel: bar.roomy
        tip: qsTr("Hàng dễ vỡ, tem niêm phong, QC… In đen trắng sắc nét, kéo góc để đổi cỡ."); onClicked: bar.showSymbols() }

    Separator { vertical: true; Layout.leftMargin: Theme.s1; Layout.rightMargin: Theme.s1 }

    // ---------------------------------------------------------------- history
    IconButton { iconName: "undo"; tip: qsTr("Hoàn tác (Ctrl+Z)"); enabled: Doc.canUndo; onClicked: Doc.undo() }
    IconButton { iconName: "redo"; tip: qsTr("Làm lại (Ctrl+Y)"); enabled: Doc.canRedo; onClicked: Doc.redo() }

    // ---------------------------------------------------------------- text formatting (only with one text selected)
    Separator { visible: bar.selText; vertical: true; Layout.leftMargin: Theme.s1; Layout.rightMargin: Theme.s1 }
    IconButton { visible: bar.selText; iconName: "edit"; tip: qsTr("Sửa chữ (nhấp đúp)"); onClicked: bar.editTextRequested(bar.selFirst) }
    IconButton { visible: bar.selText; text: "A−"; tip: qsTr("Giảm cỡ chữ 1 pt"); onClicked: Doc.changeFontSize(-5) }
    IconButton { visible: bar.selText; text: "A+"; tip: qsTr("Tăng cỡ chữ 1 pt"); onClicked: Doc.changeFontSize(5) }
    IconButton { visible: bar.selText; text: "B"; font.bold: true; tip: qsTr("In đậm")
        active: { var dep = Doc.overlay; return bar.selText && Doc.elementBold(bar.selFirst) }   // overlay changes on every commit
        onClicked: Doc.setProp("bold", !Doc.elementBold(bar.selFirst)) }

    // ---------------------------------------------------------------- arrange the selection (greyed out with nothing selected)
    Separator { vertical: true; Layout.leftMargin: Theme.s1; Layout.rightMargin: Theme.s1 }
    IconButton { iconName: "duplicate"; enabled: bar.sel > 0; tip: qsTr("Nhân bản (Ctrl+D)"); onClicked: Doc.duplicateSelected() }
    IconButton { iconName: "rotl"; enabled: bar.editable; tip: bar.sel > 1 ? qsTr("Xoay cả khối −90°") : "Xoay −90°"; onClicked: Doc.rotateBy(-90) }
    IconButton { iconName: "rotr"; enabled: bar.editable; tip: bar.sel > 1 ? qsTr("Xoay cả khối 90°") : "Xoay 90°"; onClicked: Doc.rotateBy(90) }
    IconButton { iconName: "centerh"; enabled: bar.editable; tip: qsTr("Căn giữa theo chiều ngang của tem"); onClicked: Doc.centerOnLabel("h") }
    IconButton { iconName: "centerv"; enabled: bar.editable; tip: qsTr("Căn giữa theo chiều dọc của tem"); onClicked: Doc.centerOnLabel("v") }
    IconButton { iconName: "up"; enabled: bar.sel === 1; tip: qsTr("Đưa lớp lên"); onClicked: Doc.reorder(-1) }
    IconButton { iconName: "down"; enabled: bar.sel === 1; tip: qsTr("Đưa lớp xuống"); onClicked: Doc.reorder(1) }
    IconButton { visible: !Doc.canUngroup; iconName: "group"; enabled: Doc.canGroup; tip: qsTr("Nhóm các phần tử đang chọn (Ctrl+G)"); onClicked: Doc.groupSelected() }
    IconButton { visible: Doc.canUngroup; iconName: "ungroup"; tip: qsTr("Bỏ nhóm (Ctrl+Shift+G)"); onClicked: Doc.ungroupSelected() }
    IconButton { iconName: Doc.selectionLocked ? "lock" : "unlock"; enabled: bar.sel > 0; active: bar.sel > 0 && Doc.selectionLocked
        tip: Doc.selectionLocked ? qsTr("Mở khoá") : qsTr("Khoá vị trí"); onClicked: Doc.setLocked(!Doc.selectionLocked) }
    IconButton { iconName: Doc.selectionPrinted ? "printer" : "noprint"; enabled: bar.sel > 0; danger: true; active: bar.sel > 0 && !Doc.selectionPrinted
        tip: Doc.selectionPrinted ? qsTr("Đang in — bấm để không in phần đã chọn (vẫn giữ trên tem)") : qsTr("Không in — bấm để in lại phần đã chọn")
        onClicked: Doc.setPrinted(!Doc.selectionPrinted) }
    IconButton { iconName: "trash"; danger: true; enabled: bar.editable; tip: qsTr("Xoá (Del)"); onClicked: Doc.deleteSelected() }

    Item { Layout.fillWidth: true }
}
