import QtQuick
import QtQuick.Controls.Basic as C
import QtQuick.Layouts
import "../theme"
import "../components"

// "Print this element only when …": a sentence built from a field, a comparison and a value, with a live check
// against the data row on screen.
AppDialog {
    id: d
    objectName: "conditionDlg"
    title: qsTr("Điều kiện in")
    subtitle: qsTr("Phần tử đang chọn chỉ in khi đúng điều kiện")
    property var fields: []
    property string field: ""
    property string op: "filled"
    property string value: ""
    readonly property var cond: ({field: field, op: op, value: value})
    readonly property bool needsValue: ["eq", "ne", "contains", "gte", "lte"].indexOf(op) >= 0
    readonly property var ops: [
        {op: "filled", text: qsTr("có dữ liệu")}, {op: "empty", text: qsTr("để trống")},
        {op: "eq", text: qsTr("bằng")}, {op: "ne", text: qsTr("khác")}, {op: "contains", text: qsTr("chứa")},
        {op: "gte", text: qsTr("từ (≥)")}, {op: "lte", text: qsTr("đến (≤)")}]

    function openFor() {
        var info = Doc.conditionInfo(Data.headers)
        fields = info.fields
        var c = info.cond || {}
        field = c.field || (fields.length ? fields[0] : "")
        op = c.op || "filled"; value = c.value || ""
        open()
    }
    function apply() { Doc.setCondition(needsValue || op === "filled" || op === "empty" ? cond : {}); close() }

    body: [
        ColumnLayout {
            Layout.preferredWidth: 480
            spacing: Theme.s4

            // the sentence
            Rectangle {
                Layout.fillWidth: true; implicitHeight: sent.implicitHeight + Theme.s4 * 2; radius: Theme.radiusLg
                color: Theme.dataSoft; border.width: 1; border.color: Qt.alpha(Theme.data, 0.25)
                RowLayout {
                    id: sent
                    anchors.fill: parent; anchors.margins: Theme.s4; spacing: Theme.s3
                    Rectangle { width: 36; height: 36; radius: 10; color: Theme.surface
                        Icon { anchors.centerIn: parent; name: "filter"; size: 18; color: Theme.data } }
                    Text { Layout.fillWidth: true; wrapMode: Text.Wrap
                        text: d.field ? Doc.describeCondition(d.cond) : qsTr("Chưa có cột dữ liệu nào. Nạp dữ liệu hoặc thêm câu hỏi khi in trước.")
                        font.family: Theme.fontFamily; font.pixelSize: Theme.fsMd; font.weight: Font.DemiBold; color: Theme.text }
                }
            }

            GridLayout {
                Layout.fillWidth: true; columns: 2; columnSpacing: Theme.s3; rowSpacing: Theme.s3
                Cap { text: qsTr("Khi cột") }
                ComboField {
                    objectName: "condField"
                    Layout.fillWidth: true; model: d.fields
                    currentIndex: Math.max(0, d.fields.indexOf(d.field))
                    onActivated: (i) => d.field = d.fields[i]
                }
                Cap { text: qsTr("Điều kiện"); Layout.alignment: Qt.AlignTop; Layout.topMargin: 7 }
                Flow {
                    Layout.fillWidth: true; spacing: Theme.s2
                    Repeater {
                        model: d.ops
                        C.AbstractButton {
                            id: chip
                            required property var modelData
                            readonly property bool on: d.op === modelData.op
                            hoverEnabled: true
                            implicitHeight: 30; implicitWidth: ct.implicitWidth + 24
                            onClicked: d.op = modelData.op
                            background: Rectangle { radius: 15
                                color: chip.on ? Theme.data : chip.hovered ? Theme.hover : Theme.surface
                                border.width: 1; border.color: chip.on ? Theme.data : Theme.borderStrong
                                Behavior on color { ColorAnimation { duration: Theme.dFast } } }
                            contentItem: Text { id: ct; text: chip.modelData.text; horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter; font.family: Theme.fontFamily; font.pixelSize: Theme.fsBase
                                font.weight: chip.on ? Font.DemiBold : Font.Normal
                                color: chip.on ? (Theme.dark ? "#160d2e" : "#ffffff") : Theme.text }
                        }
                    }
                }
                Cap { text: qsTr("Giá trị"); visible: d.needsValue }
                AppTextField { objectName: "condValue"; visible: d.needsValue; Layout.fillWidth: true; text: d.value
                    placeholderText: d.op === "gte" || d.op === "lte" ? qsTr("vd. 100") : qsTr("vd. Hàng mẫu")
                    onTextEdited: d.value = text }
            }

            // live check on the row on screen
            Rectangle {
                readonly property string verdict: d.field ? Doc.conditionVerdict(d.cond) : ""
                Layout.fillWidth: true; implicitHeight: 40; radius: Theme.radiusMd
                color: verdict === "print" ? Theme.printSoft : verdict === "hide" ? Theme.warningSoft : Theme.surfaceAlt
                Behavior on color { ColorAnimation { duration: Theme.dBase } }
                RowLayout {
                    anchors.fill: parent; anchors.leftMargin: Theme.s3; anchors.rightMargin: Theme.s3; spacing: Theme.s2
                    Icon { name: parent.parent.verdict === "print" ? "check" : parent.parent.verdict === "hide" ? "noprint" : "data"; size: 16
                        color: parent.parent.verdict === "print" ? Theme.success : parent.parent.verdict === "hide" ? Theme.warning : Theme.textFaint }
                    Text { Layout.fillWidth: true; elide: Text.ElideRight
                        text: parent.parent.verdict === "print" ? qsTr("Dòng dữ liệu đang xem: phần tử này sẽ in")
                            : parent.parent.verdict === "hide" ? qsTr("Dòng dữ liệu đang xem: phần tử này bị ẩn")
                            : qsTr("Chưa có dữ liệu để thử. Khi chưa nạp dữ liệu, phần tử vẫn hiện.")
                        font.family: Theme.fontFamily; font.pixelSize: Theme.fsSm; color: Theme.textMuted }
                }
            }
        }
    ]
    buttons: [
        AppButton { text: qsTr("Bỏ điều kiện"); kind: "ghost"; onClicked: { Doc.setCondition({}); d.close() } },
        Item { Layout.preferredWidth: 80 },
        AppButton { text: qsTr("Huỷ"); kind: "ghost"; onClicked: d.close() },
        AppButton { objectName: "condApply"; text: qsTr("Áp dụng"); kind: "primary"; enabled: d.field.length > 0; onClicked: d.apply() }
    ]

    component Cap: Text {
        font.family: Theme.fontFamily; font.pixelSize: Theme.fsSm; font.weight: Font.DemiBold; color: Theme.textMuted
    }
}
