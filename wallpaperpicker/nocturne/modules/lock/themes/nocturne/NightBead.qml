import QtQuick
import QtQuick.Shapes

// One character of the password: a small bead of light or, on Vesper, a drop
// of blood that falls into place. Its pale rim and glint keep it readable
// where red looks dark. `spent`: the password was wrong.
Item {
    id: bead

    property string kind: "vesper"
    property real size: 11
    property bool spent: false
    property bool still: false
    readonly property var pal: Night.of(kind)
    readonly property bool drop: kind === "vesper"

    width: drop ? size * 1.35 : size
    height: drop ? size * 2 : size * 1.36

    Rectangle {
        anchors.fill: parent
        visible: !bead.drop
        radius: width / 2
        color: bead.spent ? bead.pal.dark : bead.pal.light
    }

    Shape {
        id: blood
        readonly property real w: bead.width
        readonly property real h: bead.height
        width: w
        height: h
        visible: bead.drop
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeColor: bead.spent ? "#8a6a6e" : "#ffb3b5"
            strokeWidth: Math.max(1, bead.size * 0.1)
            joinStyle: ShapePath.RoundJoin
            fillGradient: LinearGradient {
                x1: 0; y1: 0
                x2: blood.w; y2: blood.h
                GradientStop { position: 0; color: bead.spent ? bead.pal.dark : "#f0485a" }
                GradientStop { position: 1; color: bead.spent ? bead.pal.night : "#a30d22" }
            }
            startX: blood.w / 2
            startY: 0
            PathCubic { x: blood.w; y: blood.h * 0.67; control1X: blood.w * 0.56; control1Y: blood.h * 0.24; control2X: blood.w; control2Y: blood.h * 0.44 }
            PathCubic { x: blood.w / 2; y: blood.h; control1X: blood.w; control1Y: blood.h * 0.87; control2X: blood.w * 0.78; control2Y: blood.h }
            PathCubic { x: 0; y: blood.h * 0.67; control1X: blood.w * 0.22; control1Y: blood.h; control2X: 0; control2Y: blood.h * 0.87 }
            PathCubic { x: blood.w / 2; y: 0; control1X: 0; control1Y: blood.h * 0.44; control2X: blood.w * 0.44; control2Y: blood.h * 0.24 }
        }

        Rectangle {
            visible: !bead.spent
            x: blood.w * 0.22
            y: blood.h * 0.56
            width: blood.w * 0.2
            height: blood.h * 0.2
            radius: width / 2
            rotation: 12
            color: "#ffe9e4"
        }
    }

    onVisibleChanged: if (visible && drop && !still) fall.restart()

    ParallelAnimation {
        id: fall
        NumberAnimation { target: blood; property: "y"; from: -bead.size * 3; to: 0; duration: 210; easing.type: Easing.InQuad }
        NumberAnimation { target: blood; property: "opacity"; from: 0; to: 1; duration: 120 }
    }
}
