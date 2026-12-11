import QtQuick
import QtQuick.Controls.Basic as C
import "../theme"

// Card tile for the automatic fields: a tinted icon chip, a title, and a live sample of what it prints.
C.AbstractButton {
    id: t
    property string iconName: ""
    property string sample: ""
    property string tip: ""
    property bool used: false                 // the template already prints this field
    property color tint: Theme.auto
    property color tintSoft: Theme.autoSoft
    implicitHeight: 58
    hoverEnabled: true
    focusPolicy: Qt.TabFocus

    background: Item {
        Rectangle {                           // soft lift shadow on hover
            anchors.fill: card; anchors.topMargin: 3; anchors.bottomMargin: -3
            radius: card.radius; color: Theme.shadowSoft
            opacity: t.hovered ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Theme.dBase } }
        }
        Rectangle {
            id: card
            width: parent.width; height: parent.height
            y: t.hovered && !t.down ? -1 : 0
            Behavior on y { NumberAnimation { duration: Theme.dBase; easing.type: Easing.OutCubic } }
            radius: Theme.radiusLg
            color: t.down ? Theme.pressed : Theme.surface
            border.width: t.visualFocus ? 2 : 1
            border.color: t.hovered || t.visualFocus ? t.tint : Theme.border
            Behavior on border.color { ColorAnimation { duration: Theme.dFast } }
        }
    }
    contentItem: Item {
        y: t.hovered && !t.down ? -1 : 0
        Behavior on y { NumberAnimation { duration: Theme.dBase; easing.type: Easing.OutCubic } }
        Rectangle {
            id: chip
            anchors.left: parent.left; anchors.leftMargin: 10; anchors.verticalCenter: parent.verticalCenter
            width: 34; height: 34; radius: 10
            color: t.tintSoft
            Icon { anchors.centerIn: parent; name: t.iconName; size: 18; stroke: 1.7; color: t.tint }
        }
        Column {
            anchors.left: chip.right; anchors.leftMargin: 10; anchors.right: parent.right; anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2
            Text { width: parent.width; text: t.text; elide: Text.ElideRight
                font.family: Theme.fontFamily; font.pixelSize: Theme.fsBase; font.weight: Font.DemiBold; color: Theme.text }
            Text { width: parent.width; text: t.sample; elide: Text.ElideRight; visible: text.length > 0
                font.family: Theme.fontFamily; font.pixelSize: Theme.fsXs; color: Theme.textFaint }
        }
        Rectangle {                           // "already on the label" dot
            visible: t.used
            anchors.right: parent.right; anchors.top: parent.top; anchors.margins: 7
            width: 7; height: 7; radius: 3.5; color: t.tint
        }
    }
    C.ToolTip.visible: hovered && tip.length > 0
    C.ToolTip.text: tip
    C.ToolTip.delay: 500
}
