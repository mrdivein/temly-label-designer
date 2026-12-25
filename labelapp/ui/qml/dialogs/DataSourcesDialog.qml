import QtQuick
import QtQuick.Controls.Basic as C
import QtQuick.Layouts
import "../theme"
import "../components"

// Every saved data source: open, name, change the link, remove from the list, or add one.
AppDialog {
    id: d
    signal addExcel()
    signal addGoogle()
    signal addJson()
    signal editGoogle(var source)
    signal renameRequested(var source)
    title: qsTr("Quản lý bộ dữ liệu")
    contentPadding: 0
    width: Math.min(parent ? parent.width - 80 : 860, 860)
    height: Math.min(parent ? parent.height - 80 : 560, 560)
    readonly property var kinds: ({ google: "Google Sheet", excel: "Excel", json: "JSON" })
    property var removing: null
    function when(iso) { return iso.length >= 16 ? iso.substr(8, 2) + "/" + iso.substr(5, 2) + "/" + iso.substr(0, 4) + " " + iso.substr(11, 5) : "" }

    body: [
        ColumnLayout {
            Layout.fillWidth: true; Layout.fillHeight: true; spacing: 0
            RowLayout {
                Layout.fillWidth: true; Layout.margins: Theme.s3; Layout.leftMargin: Theme.s5; Layout.rightMargin: Theme.s5; spacing: Theme.s2
                Text { text: qsTr("Thêm"); font.family: Theme.fontFamily; font.pixelSize: Theme.fsBase; color: Theme.textMuted }
                AppButton { text: "Google Sheet…"; onClicked: d.addGoogle() }
                AppButton { text: "Excel…"; onClicked: d.addExcel() }
                AppButton { text: "JSON…"; onClicked: d.addJson() }
                Item { Layout.fillWidth: true }
            }
            Separator { Layout.fillWidth: true }
            ListView {
                id: list
                objectName: "sourceList"
                Layout.fillWidth: true; Layout.fillHeight: true
                clip: true; model: Data.sources
                boundsBehavior: Flickable.StopAtBounds
                C.ScrollBar.vertical: C.ScrollBar {}
                Text { visible: list.count === 0; anchors.centerIn: parent; text: qsTr("Chưa có bộ dữ liệu nào"); color: Theme.textFaint
                    font.family: Theme.fontFamily; font.pixelSize: Theme.fsBase }
                delegate: Rectangle {
                    id: row
                    required property var modelData
                    width: list.width; height: 58
                    color: modelData.active ? Theme.selected : hov.hovered ? Theme.hover : Theme.surface
                    HoverHandler { id: hov }
                    TapHandler { onDoubleTapped: openBtn.clicked() }
                    Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Theme.border }
                    RowLayout {
                        anchors.fill: parent; anchors.leftMargin: Theme.s5; anchors.rightMargin: Theme.s5; spacing: Theme.s3
                        ColumnLayout {
                            Layout.fillWidth: true; spacing: 2
                            Text { text: row.modelData.name; Layout.fillWidth: true; elide: Text.ElideRight; textFormat: Text.PlainText
                                font.family: Theme.fontFamily; font.pixelSize: Theme.fsMd; font.weight: Font.DemiBold; color: Theme.text }
                            Text { Layout.fillWidth: true; elide: Text.ElideMiddle; textFormat: Text.PlainText
                                text: row.modelData.missing ? qsTr("Không thấy tệp: ") + row.modelData.location
                                    : (row.modelData.tab.length ? row.modelData.tab + "  ·  " : "") + row.modelData.location
                                font.family: Theme.fontFamily; font.pixelSize: Theme.fsSm; color: row.modelData.missing ? Theme.danger : Theme.textMuted }
                        }
                        Text { text: d.kinds[row.modelData.kind]; Layout.preferredWidth: 92; font.family: Theme.fontFamily; font.pixelSize: Theme.fsSm; color: Theme.textMuted }
                        Text { text: d.when(row.modelData.last_used); Layout.preferredWidth: 112; font.family: Theme.fontFamily; font.pixelSize: Theme.fsSm; color: Theme.textMuted }
                        AppButton { id: openBtn; text: row.modelData.active ? qsTr("Đang mở") : qsTr("Mở"); compact: true; Layout.preferredWidth: 78
                            enabled: !row.modelData.active && !row.modelData.missing && !Data.loading
                            onClicked: if (enabled) { Data.openSource(row.modelData.id); d.close() } }
                        IconButton { iconName: "edit"; tip: row.modelData.kind === "google" ? qsTr("Sửa tên, link, trang") : qsTr("Đổi tên")
                            onClicked: row.modelData.kind === "google" ? d.editGoogle(row.modelData) : d.renameRequested(row.modelData) }
                        IconButton { iconName: "trash"; danger: true; tip: qsTr("Xoá khỏi danh sách"); onClicked: { d.removing = row.modelData; removeDlg.open() } }
                    }
                }
            }
        }
    ]
    buttons: [ AppButton { text: qsTr("Đóng"); kind: "ghost"; onClicked: d.close() } ]

    AppDialog {
        id: removeDlg
        title: qsTr("Xoá bộ dữ liệu khỏi danh sách?")
        body: [ Text { text: d.removing ? d.removing.name + "\n\n" + qsTr("Tệp hoặc Google Sheet gốc vẫn còn nguyên.") : ""; Layout.preferredWidth: 380; wrapMode: Text.Wrap
            textFormat: Text.PlainText; font.family: Theme.fontFamily; font.pixelSize: Theme.fsBase; color: Theme.text } ]
        buttons: [
            AppButton { text: qsTr("Huỷ"); kind: "ghost"; onClicked: removeDlg.close() },
            AppButton { text: qsTr("Xoá"); kind: "danger"; onClicked: { Data.removeSource(d.removing.id); removeDlg.close() } }
        ]
    }
}
