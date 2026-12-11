import QtQuick
import QtQuick.Controls.Basic as C
import "../theme"

C.Menu {
    id: m
    padding: 6
    // size to the widest item (label + shortcut), measured each time the menu opens
    property real widestItem: 0
    onAboutToShow: {
        var w = 0
        for (var i = 0; i < count; i++) { var it = itemAt(i); if (it && it.visible) w = Math.max(w, it.implicitWidth) }
        widestItem = w
    }
    implicitWidth: Math.max(190, widestItem + leftPadding + rightPadding)
    font.family: Theme.fontFamily; font.pixelSize: Theme.fsBase
    enter: Transition { ParallelAnimation {
        NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.dFast }
        NumberAnimation { property: "scale"; from: 0.97; to: 1; duration: Theme.dBase; easing.type: Easing.OutCubic } } }
    exit: Transition { NumberAnimation { property: "opacity"; from: 1; to: 0; duration: 90 } }
    background: Rectangle {
        implicitWidth: 190
        radius: Theme.radiusLg; color: Theme.surface
        border.width: 1; border.color: Theme.border
        // soft two-layer drop shadow (plain rectangles: no offscreen effect pass)
        Rectangle { z: -1; anchors.fill: parent; anchors.margins: -1; anchors.topMargin: 2; anchors.bottomMargin: -6; radius: parent.radius + 2; color: Theme.shadowSoft }
        Rectangle { z: -1; anchors.fill: parent; anchors.topMargin: 1; anchors.bottomMargin: -2; radius: parent.radius; color: Theme.shadowSoft }
    }
}
