import QtQuick
import QtQuick.Controls.Basic as C
import "../theme"

// Radio-style card: a title and one line of explanation; the chosen card gets an accent ring and a check.
C.AbstractButton {
    id: c
    property string detail: ""
    property bool selected: false
    property color tint: Theme.accent
    implicitHeight: col.implicitHeight + 22
    hoverEnabled: true
    focusPolicy: Qt.TabFocus
    background: Rectangle {
        radius: Theme.radiusLg
        color: c.selected ? Qt.alpha(c.tint, Theme.dark ? 0.14 : 0.07) : c.hovered ? Theme.hover : Theme.surface
        border.width: c.selected ? 2 : 1
        border.color: c.selected ? c.tint : c.hovered ? Theme.textFaint : Theme.border
        Behavior on color { ColorAnimation { duration: Theme.dFast } }
    }
    contentItem: Item {
        Rectangle {
            id: dot
            anchors.left: parent.left; anchors.leftMargin: 12; anchors.top: parent.top; anchors.topMargin: 12
            width: 18; height: 18; radius: 9
            color: c.selected ? c.tint : "transparent"
            border.width: c.selected ? 0 : 1.5; border.color: Theme.borderStrong
            Icon { anchors.centerIn: parent; visible: c.selected; name: "check"; size: 12; stroke: 2.4; color: Theme.surface }
        }
        Column {
            id: col
            anchors.left: dot.right; anchors.leftMargin: 10; anchors.right: parent.right; anchors.rightMargin: 12
            anchors.top: parent.top; anchors.topMargin: 11
            spacing: 3
            Text { width: parent.width; text: c.text; wrapMode: Text.Wrap
                font.family: Theme.fontFamily; font.pixelSize: Theme.fsBase; font.weight: Font.DemiBold; color: Theme.text }
            Text { width: parent.width; text: c.detail; wrapMode: Text.Wrap; visible: text.length > 0
                font.family: Theme.fontFamily; font.pixelSize: Theme.fsSm; color: Theme.textMuted }
        }
    }
}
