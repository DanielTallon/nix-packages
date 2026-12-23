import QtQuick
import QtQuick.Shapes

// A seed-pod lamp on its thread: a ribbed husk, dark when out, with a
// flame-bright seed and a halo when lit (`lit` 0..1). `swing` in degrees,
// about the top of the thread.
Item {
    id: pod

    property real lit: 1
    property real size: 40
    property real thread: 60
    property real swing: 0
    property color husk: Gloam.husk
    property color flame: Gloam.lamp

    width: size
    height: thread + size * 1.5
    transform: Rotation {
        origin.x: pod.width / 2
        origin.y: 0
        angle: pod.swing
    }

    Rectangle {
        x: (pod.width - width) / 2
        width: Math.max(1, pod.size * 0.035)
        height: pod.thread + 1
        color: Qt.lighter(pod.husk, 1.25)
    }

    // The halo.
    Shape {
        id: halo
        width: pod.size * 5
        height: width
        x: (pod.width - width) / 2
        y: pod.thread + pod.size * 0.75 - height / 2
        opacity: pod.lit
        visible: pod.lit > 0.01

        ShapePath {
            strokeColor: "transparent"
            fillGradient: RadialGradient {
                centerX: halo.width / 2
                centerY: halo.height / 2
                centerRadius: halo.width / 2
                focalX: centerX
                focalY: centerY
                GradientStop { position: 0; color: Gloam.alpha(pod.flame, 0.42) }
                GradientStop { position: 0.35; color: Gloam.alpha(pod.flame, 0.12) }
                GradientStop { position: 1; color: Gloam.alpha(pod.flame, 0) }
            }
            PathAngleArc {
                centerX: halo.width / 2
                centerY: halo.height / 2
                radiusX: halo.width / 2
                radiusY: halo.height / 2
                sweepAngle: 360
            }
        }
    }

    Shape {
        y: pod.thread
        width: pod.size
        height: pod.size * 1.5
        preferredRendererType: Shape.CurveRenderer

        // The husk: narrow at the stalk, round below, drawn to a point.
        ShapePath {
            strokeColor: Qt.lighter(pod.husk, 1.5)
            strokeWidth: Math.max(1, pod.size * 0.035)
            fillColor: Qt.tint(Qt.darker(pod.husk, 1.7), Gloam.alpha(pod.flame, 0.5 * pod.lit))
            startX: pod.size * 0.5
            startY: 0
            PathCubic { x: pod.size * 0.5; y: pod.size * 1.5; control1X: pod.size * 1.02; control1Y: pod.size * 0.3; control2X: pod.size * 1.1; control2Y: pod.size * 1.05 }
            PathCubic { x: pod.size * 0.5; y: 0; control1X: -pod.size * 0.1; control1Y: pod.size * 1.05; control2X: -pod.size * 0.02; control2Y: pod.size * 0.3 }
        }

        // The seed inside.
        ShapePath {
            strokeColor: "transparent"
            fillColor: Qt.tint(Qt.darker(pod.husk, 1.25), Gloam.alpha(pod.flame, pod.lit))
            startX: pod.size * 0.5
            startY: pod.size * 0.38
            PathCubic { x: pod.size * 0.5; y: pod.size * 1.2; control1X: pod.size * 0.74; control1Y: pod.size * 0.66; control2X: pod.size * 0.76; control2Y: pod.size * 1.04 }
            PathCubic { x: pod.size * 0.5; y: pod.size * 0.38; control1X: pod.size * 0.24; control1Y: pod.size * 1.04; control2X: pod.size * 0.26; control2Y: pod.size * 0.66 }
        }

        // Its ribs.
        ShapePath {
            strokeColor: Qt.lighter(pod.husk, 1.3)
            strokeWidth: Math.max(1, pod.size * 0.03)
            fillColor: "transparent"
            startX: pod.size * 0.5
            startY: 0
            PathCubic { x: pod.size * 0.5; y: pod.size * 1.5; control1X: pod.size * 0.18; control1Y: pod.size * 0.45; control2X: pod.size * 0.18; control2Y: pod.size * 1.05 }
            PathCubic { x: pod.size * 0.5; y: 0; control1X: pod.size * 0.82; control1Y: pod.size * 1.05; control2X: pod.size * 0.82; control2Y: pod.size * 0.45 }
        }
    }
}
