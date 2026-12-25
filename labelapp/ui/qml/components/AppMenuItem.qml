import QtQuick
import QtQuick.Controls.Basic as C
import "../theme"

C.MenuItem {
    id: mi
    property string hint: ""
    implicitHeight: 34
    leftPadding: Theme.s3; rightPadding: Theme.s3; topPadding: 0; bottomPadding: 0
    font.family: Theme.fontFamily; font.pixelSize: Theme.fsBase
    indicator: null
    readonly property real checkW: mi.checkable ? 22 : 0
    contentItem: Item {
        implicitWidth: mi.checkW + label.implicitWidth + (hintText.visible ? hintText.implicitWidth + Theme.s5 : 0)
        Icon { visible: mi.checkable && mi.checked; name: "check"; size: 15; stroke: 2; color: Theme.accent; anchors.verticalCenter: parent.verticalCenter }
        Text { id: label; text: mi.text; font: mi.font; anchors.verticalCenter: parent.verticalCenter; x: mi.checkW
            color: mi.enabled ? Theme.text : Theme.disabledFg; elide: Text.ElideRight; width: parent.width - mi.checkW - (hintText.visible ? hintText.implicitWidth + Theme.s4 : 0) }
        Text { id: hintText; visible: mi.hint.length > 0; text: Theme.keys(mi.hint); anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
            font.family: Theme.fontFamily; font.pixelSize: Theme.fsSm; color: Theme.textFaint }
    }
    background: Rectangle { radius: Theme.radiusSm; color: mi.highlighted && mi.enabled ? Theme.accentSoft : "transparent" }
}
