import QtQuick
import QtQuick.Controls.Basic as C
import "../theme"

// kind: "primary" (blue, editing) | "print" (green, printing) | "data" (violet outline, data source) | "secondary" | "ghost" | "danger"
C.Button {
    id: b
    property string kind: "secondary"
    property bool compact: false
    property bool large: false
    property string glyph: ""          // optional leading glyph
    property string iconName: ""       // optional leading line icon (Theme Icons); wins over glyph
    readonly property bool filled: kind === "primary" || kind === "print"
    implicitHeight: large ? Theme.controlHLg : compact ? Theme.controlHSm : Theme.controlH
    implicitWidth: Math.max(compact ? 28 : 64, contentItem.implicitWidth + (compact ? Theme.s3 : Theme.s4) * 2)
    leftPadding: 0; rightPadding: 0; topPadding: 0; bottomPadding: 0
    focusPolicy: Qt.TabFocus
    hoverEnabled: true

    readonly property color fillColor: !enabled ? (filled ? Theme.border : "transparent")
        : kind === "primary" ? (down ? Theme.accentPressed : hovered ? Theme.accentHover : Theme.accent)
        : kind === "print" ? (down ? Theme.printPressed : hovered ? Theme.printHover : Theme.printColor)
        : kind === "danger" ? (down ? Theme.pressed : hovered ? Theme.dangerSoft : "transparent")
        : kind === "data" ? (down ? Theme.pressed : hovered ? Theme.dataSoft : Theme.surface)
        : kind === "ghost" ? (down ? Theme.pressed : hovered ? Theme.hover : "transparent")
        : (down ? Theme.pressed : hovered ? Theme.hover : Theme.surface)

    background: Rectangle {
        radius: Theme.radiusMd
        color: b.fillColor
        border.width: b.kind === "secondary" || b.kind === "danger" || b.kind === "data" ? 1 : 0
        border.color: b.kind === "danger" ? Qt.alpha(Theme.danger, 0.6) : b.kind === "data" ? Theme.data
                    : (b.hovered ? Theme.textFaint : Theme.borderStrong)
        Behavior on color { ColorAnimation { duration: Theme.dFast } }
        Rectangle {                               // keyboard focus ring
            anchors.fill: parent; anchors.margins: -2; radius: parent.radius + 2
            color: "transparent"; border.width: 2; border.color: Theme.accent
            visible: b.visualFocus; opacity: 0.7
        }
    }
    readonly property color fgColor: !enabled ? Theme.disabledFg
             : kind === "primary" ? Theme.accentText
             : kind === "print" ? Theme.onPrint
             : kind === "danger" ? Theme.danger
             : kind === "data" ? Theme.data : Theme.text
    contentItem: Item {
        implicitWidth: cRow.implicitWidth
        implicitHeight: cText.implicitHeight
        Row {
            id: cRow
            anchors.centerIn: parent
            width: Math.min(implicitWidth, parent.width)
            spacing: 6
            Icon { id: cIcon; visible: b.iconName.length > 0; name: b.iconName; size: b.large ? 18 : 16; color: b.fgColor
                anchors.verticalCenter: parent.verticalCenter }
            Text {
                id: cText
                width: Math.min(implicitWidth, cRow.parent.width - (cIcon.visible ? cIcon.width + cRow.spacing : 0))
                visible: text.length > 0
                text: b.glyph.length && !b.iconName.length ? b.glyph + "  " + b.text : b.text
                font.family: Theme.fontFamily
                font.pixelSize: b.large ? Theme.fsMd : Theme.fsBase
                font.weight: b.filled ? Font.DemiBold : Font.Medium
                color: b.fgColor
                verticalAlignment: Text.AlignVCenter
                elide: Text.ElideRight
            }
        }
    }
}
