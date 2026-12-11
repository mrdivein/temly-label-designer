import QtQuick
import QtQuick.Shapes
import "../theme"

// A line icon from Theme Icons, drawn as a vector shape: sharp at any zoom / DPI and coloured by the theme.
Item {
    id: ic
    property string name: ""
    property color color: Theme.text
    property real size: 18
    property real stroke: 1.6                     // line width in screen pixels, whatever the size
    implicitWidth: size; implicitHeight: size
    readonly property var def: Icons.paths[name] || ({ d: "" })

    Shape {
        width: 24; height: 24
        scale: ic.size / 24; transformOrigin: Item.TopLeft
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            fillColor: "transparent"
            strokeColor: ic.color
            strokeWidth: ic.stroke * 24 / ic.size
            capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin
            PathSvg { path: ic.def.d }
        }
        ShapePath {
            fillColor: ic.def.f ? ic.color : "transparent"
            strokeColor: "transparent"; strokeWidth: 0
            PathSvg { path: ic.def.f || "M0 0" }
        }
    }
}
