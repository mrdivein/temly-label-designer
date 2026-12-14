import QtQuick
import QtQuick.Layouts
import "../theme"
import "../components"

// Asked right before printing: one large field per question (batch number, shift, …). Enter moves to the next
// field and, on the last one, prints, so a barcode scanner that ends with Enter fills the whole form by itself.
AppDialog {
    id: d
    objectName: "printInputsDlg"
    title: qsTr("Thông tin cho lần in này")
    subtitle: qsTr("Gõ hoặc quét mã. Enter để sang ô tiếp theo.")
    property var items: []
    property var callback: null
    property string confirmText: qsTr("In")

    function ask(cb, okText) {
        items = Printing.promptList()
        callback = cb; confirmText = okText || qsTr("In")
        if (!items.length) { if (cb) cb(); return }
        open()
        focusTimer.start()
    }
    function values() {
        var out = {}
        for (var i = 0; i < rep.count; i++) { var f = rep.itemAt(i); out[f.name] = f.field.text }
        return out
    }
    function accept() {
        Printing.setInputs(values())
        var cb = callback; close(); if (cb) cb()
    }
    function next(i) {
        if (i + 1 < rep.count) { var f = rep.itemAt(i + 1).field; f.forceActiveFocus(); f.selectAll() }
        else d.accept()
    }
    Timer { id: focusTimer; interval: 60; onTriggered: if (rep.count) { var f = rep.itemAt(0).field; f.forceActiveFocus(); f.selectAll() } }

    body: [
        ColumnLayout {
            Layout.preferredWidth: 440
            spacing: Theme.s4
            Repeater {
                id: rep
                model: d.items
                ColumnLayout {
                    required property var modelData
                    required property int index
                    readonly property string name: modelData.name
                    property alias field: fld
                    Layout.fillWidth: true
                    spacing: Theme.s1
                    RowLayout {
                        spacing: Theme.s2
                        Rectangle { width: 20; height: 20; radius: 10; color: fld.activeFocus ? Theme.auto : Theme.autoSoft
                            Behavior on color { ColorAnimation { duration: Theme.dFast } }
                            Text { anchors.centerIn: parent; text: String(index + 1); font.family: Theme.fontFamily; font.pixelSize: Theme.fsXs
                                font.weight: Font.Bold; color: fld.activeFocus ? (Theme.dark ? "#04201c" : "#ffffff") : Theme.auto } }
                        Text { text: modelData.label || modelData.name; font.family: Theme.fontFamily; font.pixelSize: Theme.fsMd
                            font.weight: Font.DemiBold; color: Theme.text }
                        Item { Layout.fillWidth: true }
                        Text { text: "{{" + modelData.name + "}}"; font.family: "monospace"; font.pixelSize: Theme.fsXs; color: Theme.textFaint }
                    }
                    AppTextField {
                        id: fld
                        objectName: "printInput" + index
                        Layout.fillWidth: true; Layout.preferredHeight: 44
                        font.pixelSize: 18; font.weight: Font.DemiBold
                        text: modelData.value || ""
                        selectByMouse: true
                        onAccepted: d.next(index)
                        onActiveFocusChanged: if (activeFocus) selectAll()
                    }
                }
            }
            RowLayout {
                spacing: Theme.s2
                Icon { name: "sparkle"; size: 14; color: Theme.auto }
                Text { Layout.fillWidth: true; wrapMode: Text.Wrap
                    text: qsTr("App nhớ giá trị lần trước, lần sau chỉ cần sửa chỗ khác.")
                    font.family: Theme.fontFamily; font.pixelSize: Theme.fsSm; color: Theme.textMuted }
            }
        }
    ]
    buttons: [
        AppButton { text: qsTr("Huỷ"); kind: "ghost"; onClicked: d.close() },
        AppButton { objectName: "printInputsOk"; text: d.confirmText; iconName: "printer"; kind: "primary"; onClicked: d.accept() }
    ]
}
