import QtQuick
import QtQuick.Controls.Basic as C
import QtQuick.Layouts
import "../theme"
import "../components"

// Slim status bar: label size · status message · background work · print route. Printing itself lives in the top bar.
Panel {
    id: bar
    implicitHeight: Theme.statusBarH
    color: Theme.bg
    borderTop: true

    RowLayout {
        anchors.fill: parent; anchors.leftMargin: Theme.s4; anchors.rightMargin: Theme.s4
        spacing: Theme.s3

        Text {
            text: Doc.doc.width_mm + qsTr(" × ") + Doc.doc.height_mm + " mm   ·   " + Doc.doc.dpi + " dpi   ·   " + (Doc.doc.orientation === "landscape" ? qsTr("ngang") : qsTr("dọc"))
            font.family: Theme.fontFamily; font.pixelSize: Theme.fsSm; font.weight: Font.Medium; color: Theme.textMuted
        }
        Separator { vertical: true; implicitHeight: 14 }
        Text {
            id: status
            text: (I18n.language, App.status)
            Layout.fillWidth: true; elide: Text.ElideRight
            font.family: Theme.fontFamily; font.pixelSize: Theme.fsSm; color: Theme.textMuted
            // a new message fades in instead of jumping
            onTextChanged: fadeIn.restart()
            NumberAnimation { id: fadeIn; target: status; property: "opacity"; from: 0.25; to: 1; duration: Theme.dBase; easing.type: Easing.OutCubic }
        }
        BusyIndicator2 { visible: Data.loading || Printing.printersLoading || Printing.busy; Layout.preferredHeight: 16; Layout.preferredWidth: 16 }
        Row {
            spacing: 6
            Rectangle { width: 7; height: 7; radius: 3.5; anchors.verticalCenter: parent.verticalCenter
                color: Printing.printer.length ? Theme.printColor : Theme.warning }
            Text {
                text: Printing.route.length ? qsTr("Đường in: ") + (I18n.language, I18n.tr(Printing.route)) : qsTr("Chưa chọn máy in")
                font.family: Theme.fontFamily; font.pixelSize: Theme.fsSm; color: Theme.textFaint
            }
        }
    }
}
