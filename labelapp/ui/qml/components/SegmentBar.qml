import QtQuick
import QtQuick.Controls.Basic as C
import "../theme"

// Segmented control with a sliding card under the active segment. model: [{text, icon}] or plain strings.
Rectangle {
    id: bar
    property var model: []
    property int currentIndex: 0
    property color activeColor: Theme.accent
    signal activated(int index)
    implicitHeight: 36
    radius: Theme.radiusMd; color: Theme.surfaceAlt; border.width: 1; border.color: Theme.border
    readonly property real cellW: (width - 6) / Math.max(1, model.length)

    Rectangle {
        x: 3 + bar.currentIndex * bar.cellW; y: 3; width: bar.cellW; height: bar.height - 6
        radius: Theme.radiusSm; color: Theme.surface; border.width: 1; border.color: Theme.border
        Behavior on x { NumberAnimation { duration: Theme.dBase; easing.type: Easing.OutCubic } }
        Rectangle { z: -1; anchors.fill: parent; anchors.topMargin: 1; anchors.bottomMargin: -1; radius: parent.radius; color: Theme.shadowSoft }
    }
    Row {
        x: 3; y: 3
        Repeater {
            model: bar.model
            delegate: SegmentedTab {
                required property var modelData
                required property int index
                width: bar.cellW; height: bar.height - 6
                text: typeof modelData === "string" ? modelData : modelData.text
                iconName: typeof modelData === "string" ? "" : (modelData.icon || "")
                active: index === bar.currentIndex
                onClicked: { bar.currentIndex = index; bar.activated(index) }
            }
        }
    }
}
