import QtQuick
import QtQuick.Layouts
import "../theme"

// How the selected printer is driven: ZPL (label printers) or the Windows driver (everything else). Remembered per printer.
RowLayout {
    property bool showLabel: true
    visible: !Printing.isVirtualPrinter
    spacing: Theme.s2
    Text { visible: parent.showLabel; text: qsTr("Cách in"); font.family: Theme.fontFamily; font.pixelSize: Theme.fsSm; color: Theme.textMuted }
    ComboField {
        objectName: "routeField"
        Layout.fillWidth: true; Layout.preferredWidth: 250
        model: [qsTr("ZPL, cho máy in tem"), qsTr("Driver Windows, cho máy in khác")]
        currentIndex: Printing.routeKind === "driver" ? 1 : 0
        onActivated: (i) => Printing.routeKind = ["zpl", "driver"][i]
    }
}
