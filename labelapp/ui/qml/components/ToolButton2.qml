import QtQuick
import QtQuick.Controls.Basic as C
import "../theme"

// Top-toolbar button: line icon, optional caption, optional ▾ for a drop-down, tooltip (with its shortcut).
C.AbstractButton {
    id: b
    property string iconName: ""
    property bool showLabel: true
    property bool dropDown: false
    property bool active: false
    property bool danger: false
    property color tint: Theme.text            // icon colour when idle (e.g. violet for data, green for print)
    property string tip: ""
    readonly property bool labelled: showLabel && text.length > 0
    implicitHeight: 34
    implicitWidth: row.implicitWidth + (labelled || dropDown ? Theme.s2 * 2 + 2 : 16)
    hoverEnabled: true
    focusPolicy: Qt.TabFocus

    readonly property color fg: !enabled ? Theme.disabledFg : active ? Theme.accent : (danger && hovered) ? Theme.danger : tint

    background: Rectangle {
        radius: Theme.radiusMd
        color: !b.enabled ? "transparent" : b.down ? Theme.pressed : b.active ? Theme.selected
             : b.hovered ? (b.danger ? Theme.dangerSoft : Theme.hover) : "transparent"
        Behavior on color { ColorAnimation { duration: Theme.dFast } }
        Rectangle { anchors.fill: parent; anchors.margins: -2; radius: parent.radius + 2; color: "transparent"
            border.width: 2; border.color: Theme.accent; visible: b.visualFocus; opacity: 0.7 }
    }
    contentItem: Item {
        Row {
            id: row
            anchors.centerIn: parent
            spacing: 6
            Icon { name: b.iconName; size: 18; color: b.fg; anchors.verticalCenter: parent.verticalCenter; visible: b.iconName.length > 0
                scale: b.down ? 0.92 : 1; Behavior on scale { NumberAnimation { duration: Theme.dFast; easing.type: Easing.OutCubic } } }
            Text {
                visible: b.labelled
                text: b.text
                anchors.verticalCenter: parent.verticalCenter
                font.family: Theme.fontFamily; font.pixelSize: Theme.fsBase; font.weight: Font.Medium
                color: b.enabled ? (b.active ? Theme.accent : Theme.text) : Theme.disabledFg
            }
            Icon { visible: b.dropDown; name: "chevron"; size: 12; stroke: 1.5; color: b.enabled ? Theme.textFaint : Theme.disabledFg
                anchors.verticalCenter: parent.verticalCenter }
        }
    }
    C.ToolTip.visible: hovered && tip.length > 0 && !b.down
    C.ToolTip.text: tip
    C.ToolTip.delay: 500
}
