import QtQuick
import QtQuick.Controls.Basic as C
import QtQuick.Layouts
import "../theme"
import "../components"

AppDialog {
    id: d
    title: "Google Sheets"
    subtitle: qsTr("Trang tính phải được chia sẻ “Bất kỳ ai có đường liên kết – Người xem”. Liên kết sẽ được ghi nhớ.")
    property string editing: ""           // id of the saved source being changed, "" when adding one
    function openNew() { editing = ""; nm.text = ""; url.text = ""; tab.text = Data.googleDefaults.tab; open(); url.forceActiveFocus() }
    function openEdit(s) { editing = s.id; nm.text = s.name; url.text = s.location; tab.text = s.tab; open(); nm.forceActiveFocus() }

    body: [
        ColumnLayout {
            Layout.preferredWidth: 540; spacing: Theme.s3
            PropertyRow { label: qsTr("Tên bộ dữ liệu"); labelWidth: 110; AppTextField { id: nm; Layout.fillWidth: true } }
            PropertyRow { label: qsTr("Đường dẫn hoặc ID trang tính"); labelWidth: 110; AppTextField { id: url; Layout.fillWidth: true; selectByMouse: true } }
            PropertyRow { label: qsTr("Tên trang (tab)"); labelWidth: 110; AppTextField { id: tab; Layout.fillWidth: true; onAccepted: load.clicked() } }
        }
    ]
    buttons: [
        AppButton { text: qsTr("Huỷ"); kind: "ghost"; onClicked: d.close() },
        AppButton { id: load; text: qsTr("Tải"); kind: "primary"; enabled: url.text.trim().length > 0 && !Data.loading
            onClicked: { Data.loadGoogle(url.text, tab.text, nm.text, d.editing); d.close() } }
    ]
}
