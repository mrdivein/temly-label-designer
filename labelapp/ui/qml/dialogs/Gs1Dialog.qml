import QtQuick
import QtQuick.Controls.Basic as C
import QtQuick.Layouts
import "../theme"
import "../components"

// GS1-128 builder: one row per Application Identifier, a live barcode, and the checks a warehouse scanner makes.
AppDialog {
    id: d
    objectName: "gs1Dlg"
    title: qsTr("Mã vạch GS1-128")
    subtitle: qsTr("Mã thùng chuẩn GS1: GTIN, số lô, hạn dùng, số lượng…")
    contentPadding: 0
    property bool editing: false          // true: change the selected barcode, false: insert a new one
    property var rows: []                 // [{ai, title, data, fixed, maxlen, numeric}]
    property var check: ({})
    property var catalog: []
    function valueText() { return rows.map(function(r) { return "(" + r.ai + ")" + r.data }).join("") }

    function openFor(edit) {
        editing = !!edit
        catalog = Doc.gs1Catalog()
        var start = editing ? Doc.selectedValue() : "(01)(10)(17){{@HSD:yyMMdd}}"
        rows = Doc.gs1Check(start).fields
        recheck()
        open()
    }
    function recheck() { check = Doc.gs1Check(valueText()) }
    function typed(i, v) { rows[i].data = v; timer.restart() }      // in place: keeps the field's focus while typing
    function setData(i, v) { var a = rows.slice(); a[i] = Object.assign({}, a[i], {data: v}); rows = a; recheck() }
    function addAi(entry) { var a = rows.slice(); a.push(Object.assign({}, entry, {data: ""})); rows = a; recheck() }
    function remove(i) { var a = rows.slice(); a.splice(i, 1); rows = a; recheck() }
    function finish() { var t = valueText(); if (editing) Doc.setSelectedValue(t); else Doc.insertGs1(t); close() }
    Timer { id: timer; interval: 250; onTriggered: d.recheck() }

    body: [
        ColumnLayout {
            Layout.preferredWidth: 600
            spacing: 0

            // ---- live barcode ----
            Rectangle {
                Layout.fillWidth: true; Layout.preferredHeight: 176
                color: Theme.dark ? "#12151b" : "#f1f3f6"
                Rectangle {
                    id: paper
                    anchors.centerIn: parent; width: Math.min(parent.width - 48, 460); height: 132; radius: Theme.radiusMd
                    color: "#ffffff"
                    Rectangle { z: -1; anchors.fill: parent; anchors.topMargin: 3; anchors.bottomMargin: -3; radius: parent.radius; color: Theme.shadow; opacity: 0.6 }
                    Image {
                        id: bars
                        anchors.top: parent.top; anchors.topMargin: 16; anchors.horizontalCenter: parent.horizontalCenter
                        width: parent.width - 40; height: 76
                        fillMode: Image.Stretch; smooth: false; cache: false
                        source: d.check.image || ""
                        visible: source != ""
                        opacity: timer.running ? 0.45 : 1
                        Behavior on opacity { NumberAnimation { duration: Theme.dFast } }
                    }
                    Column {
                        visible: !bars.visible
                        anchors.centerIn: bars; spacing: 4
                        Icon { anchors.horizontalCenter: parent.horizontalCenter; name: "gs1"; size: 28; color: "#98a2b3" }
                        Text { text: qsTr("Mã vạch hiện ở đây khi các trường hợp lệ"); font.family: Theme.fontFamily
                            font.pixelSize: Theme.fsSm; color: "#667085" }
                    }
                    Text {
                        anchors.bottom: parent.bottom; anchors.bottomMargin: 12; anchors.horizontalCenter: parent.horizontalCenter
                        width: parent.width - 24; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideMiddle
                        text: d.check.human || ""
                        font.family: "monospace"; font.pixelSize: 13; font.weight: Font.DemiBold; color: "#101828"
                    }
                }
            }
            Rectangle { Layout.fillWidth: true; height: 1; color: Theme.border }

            // ---- fields ----
            ColumnLayout {
                Layout.fillWidth: true; Layout.margins: Theme.s5; spacing: Theme.s2
                Repeater {
                    model: d.rows
                    Rectangle {
                        id: row
                        required property var modelData
                        required property int index
                        readonly property bool fixedDigits: modelData.fixed > 0 && modelData.numeric
                        readonly property bool dyn: (modelData.data || "").indexOf("{{") >= 0
                        readonly property bool rowOk: {
                            var p = d.check.problems || []
                            for (var i = 0; i < p.length; i++) if (p[i].indexOf("(" + modelData.ai + ")") === 0) return false
                            return true
                        }
                        Layout.fillWidth: true; implicitHeight: 52; radius: Theme.radiusLg
                        color: Theme.surface; border.width: 1
                        border.color: fld.activeFocus ? Theme.accent : rowOk ? Theme.border : Qt.alpha(Theme.danger, 0.5)
                        Behavior on border.color { ColorAnimation { duration: Theme.dFast } }
                        RowLayout {
                            anchors.fill: parent; anchors.leftMargin: Theme.s3; anchors.rightMargin: Theme.s2; spacing: Theme.s3
                            Rectangle { Layout.preferredWidth: Math.max(46, aiT.implicitWidth + 14); height: 26; radius: 6; color: Theme.accentSoft
                                Text { id: aiT; anchors.centerIn: parent; text: "(" + row.modelData.ai + ")"; font.family: "monospace"
                                    font.pixelSize: Theme.fsBase; font.weight: Font.Bold; color: Theme.accent } }
                            Column {
                                Layout.preferredWidth: 150; spacing: 1
                                Text { width: parent.width; text: row.modelData.title; elide: Text.ElideRight
                                    font.family: Theme.fontFamily; font.pixelSize: Theme.fsBase; font.weight: Font.DemiBold; color: Theme.text }
                                Text { width: parent.width; elide: Text.ElideRight
                                    text: row.dyn ? qsTr("Điền khi in") : row.fixedDigits ? qsTr("%1 chữ số").arg(row.modelData.fixed)
                                        : qsTr("tối đa %1 ký tự").arg(row.modelData.maxlen)
                                    font.family: Theme.fontFamily; font.pixelSize: Theme.fsXs; color: row.dyn ? Theme.data : Theme.textFaint }
                            }
                            AppTextField {
                                id: fld
                                objectName: "gs1Field" + row.index
                                Layout.fillWidth: true
                                text: row.modelData.data
                                font.family: row.dyn ? Theme.fontFamily : "monospace"
                                color: row.dyn ? Theme.data : Theme.text
                                placeholderText: row.fixedDigits ? "0".repeat(row.modelData.fixed) : ""
                                onTextEdited: d.typed(row.index, text)
                            }
                            Icon { name: row.rowOk ? "check" : "alert"; size: 16; color: row.rowOk ? Theme.success : Theme.danger
                                Layout.preferredWidth: 16 }
                            IconButton { iconName: "data"; tip: qsTr("Lấy từ dữ liệu / tự động"); implicitWidth: 30; implicitHeight: 30
                                onClicked: { srcMenu.target = row.index; srcMenu.popup() } }
                            IconButton { iconName: "trash"; danger: true; tip: qsTr("Xoá trường"); implicitWidth: 30; implicitHeight: 30
                                onClicked: d.remove(row.index) }
                        }
                    }
                }
                RowLayout {
                    Layout.topMargin: Theme.s1; spacing: Theme.s2
                    AppButton { id: addBtn; text: qsTr("Thêm trường"); iconName: "plus"; kind: "secondary"; compact: true
                        onClicked: addMenu.popup(addBtn, 0, addBtn.height + 4) }
                    Item { Layout.fillWidth: true }
                }

                // ---- verdict ----
                Rectangle {
                    readonly property var problems: d.check.problems || []
                    Layout.fillWidth: true; Layout.topMargin: Theme.s2
                    implicitHeight: probCol.implicitHeight + Theme.s3 * 2; radius: Theme.radiusMd
                    color: problems.length ? Theme.dangerSoft : Theme.printSoft
                    Behavior on color { ColorAnimation { duration: Theme.dBase } }
                    ColumnLayout {
                        id: probCol
                        anchors.fill: parent; anchors.margins: Theme.s3; spacing: 4
                        RowLayout {
                            spacing: Theme.s2
                            Icon { name: parent.parent.parent.problems.length ? "alert" : "check"; size: 16
                                color: parent.parent.parent.problems.length ? Theme.danger : Theme.success }
                            Text { text: parent.parent.parent.problems.length ? qsTr("Cần sửa trước khi in") : qsTr("Hợp lệ, máy quét GS1 đọc được")
                                font.family: Theme.fontFamily; font.pixelSize: Theme.fsBase; font.weight: Font.DemiBold
                                color: parent.parent.parent.problems.length ? Theme.danger : Theme.success }
                        }
                        Repeater {
                            model: parent.parent.problems
                            Text { required property string modelData; Layout.fillWidth: true; leftPadding: 24; wrapMode: Text.Wrap
                                text: "• " + modelData; font.family: Theme.fontFamily; font.pixelSize: Theme.fsSm; color: Theme.textMuted }
                        }
                    }
                }
            }
        }
    ]
    buttons: [
        AppButton { text: qsTr("Huỷ"); kind: "ghost"; onClicked: d.close() },
        AppButton { objectName: "gs1Ok"; text: d.editing ? qsTr("Cập nhật mã") : qsTr("Chèn vào tem"); kind: "primary"
            enabled: d.rows.length > 0; onClicked: d.finish() }
    ]

    AppMenu {
        id: addMenu
        Instantiator {
            model: d.catalog
            delegate: AppMenuItem { required property var modelData; text: "(" + modelData.ai + ")  " + modelData.title
                onTriggered: d.addAi(modelData) }
            onObjectAdded: (i, o) => addMenu.insertItem(i, o)
            onObjectRemoved: (i, o) => addMenu.removeItem(o)
        }
    }
    AppMenu {
        id: srcMenu
        property int target: -1
        AppMenuItem { text: qsTr("Hạn dùng (YYMMDD)"); onTriggered: d.setData(srcMenu.target, "{{@HSD:yyMMdd}}") }
        AppMenuItem { text: qsTr("Ngày in (YYMMDD)"); onTriggered: d.setData(srcMenu.target, "{{@NGAY:yyMMdd}}") }
        AppMenuItem { text: qsTr("Số thứ tự"); onTriggered: d.setData(srcMenu.target, "{{@STT}}") }
        AppMenuSeparator { visible: srcCols.count > 0 }
        Instantiator {
            id: srcCols
            model: {
                var a = Data.headers.slice(), p = Printing.promptList()
                for (var i = 0; i < p.length; i++) if (a.indexOf(p[i].name) < 0) a.push(p[i].name)
                return a
            }
            delegate: AppMenuItem { required property string modelData; text: modelData
                onTriggered: d.setData(srcMenu.target, "{{" + modelData + "}}") }
            onObjectAdded: (i, o) => srcMenu.insertItem(4 + i, o)
            onObjectRemoved: (i, o) => srcMenu.removeItem(o)
        }
    }
}
