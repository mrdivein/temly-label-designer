import QtQuick
import QtQuick.Controls.Basic as C
import QtQuick.Layouts
import "../theme"
import "../components"

// Tool bar under the menu bar: insert tools · history. Tools for the selection float over it on the canvas.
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

    Item { Layout.fillWidth: true }
}
