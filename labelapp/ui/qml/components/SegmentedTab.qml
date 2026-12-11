import QtQuick
import QtQuick.Controls.Basic as C
import "../theme"

// One segment of a segmented tab bar (the moving highlight is drawn by the bar). Icon + caption + optional count.
C.AbstractButton {
    id: b
    property string iconName: ""
    property bool active: false
    property int badge: 0
    property color badgeColor: Theme.textMuted
    implicitHeight: 32
    hoverEnabled: true
    focusPolicy: Qt.TabFocus

    function shortCount(n) { return n >= 10000 ? Math.round(n / 1000) + "k" : n >= 1000 ? (Math.round(n / 100) / 10) + "k" : String(n) }

    background: Rectangle {
        radius: Theme.radiusSm
        color: !b.active && b.hovered ? Theme.hover : "transparent"
        Behavior on color { ColorAnimation { duration: Theme.dFast } }
        Rectangle { anchors.fill: parent; anchors.margins: -2; radius: parent.radius + 2; color: "transparent"
            border.width: 2; border.color: Theme.accent; visible: b.visualFocus; opacity: 0.7 }
    }
    contentItem: Item {
        Row {
            id: segRow
            anchors.centerIn: parent
            spacing: 5
            // a narrow segment (long caption, e.g. English) drops its icon first, then elides the caption
            readonly property real badgeW: badgePill.visible ? badgePill.width + spacing : 0
            readonly property bool roomForIcon: caption.implicitWidth + badgeW + 20 <= b.width - 4
            Icon { visible: segRow.roomForIcon; name: b.iconName; size: 15; stroke: 1.6; anchors.verticalCenter: parent.verticalCenter
                color: b.active ? Theme.accent : Theme.textMuted }
            Text {
                id: caption
                width: Math.min(implicitWidth, b.width - 4 - segRow.badgeW - (segRow.roomForIcon ? 20 : 0)); elide: Text.ElideRight
                text: b.text; anchors.verticalCenter: parent.verticalCenter
                font.family: Theme.fontFamily; font.pixelSize: Theme.fsSm; font.weight: b.active ? Font.DemiBold : Font.Medium
                color: b.active ? Theme.text : Theme.textMuted
            }
            Rectangle {
                id: badgePill
                visible: b.badge > 0
                anchors.verticalCenter: parent.verticalCenter
                height: 16; width: Math.max(16, bt.implicitWidth + 8); radius: 8
                color: b.active ? b.badgeColor : Theme.pressed
                Text { id: bt; anchors.centerIn: parent; text: b.shortCount(b.badge)
                    font.family: Theme.fontFamily; font.pixelSize: 10; font.weight: Font.Bold
                    color: b.active ? Theme.surface : Theme.textMuted }
            }
        }
    }
}
