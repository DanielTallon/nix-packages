import QtQuick
import QtQuick.Shapes
import qs.colors

// A round, soft light, `width` across, for the wheel's faces.
Shape {
    id: glow

    property color color: "white"
    property real strength: 0.3

    height: width

    ShapePath {
        strokeColor: "transparent"
        fillGradient: RadialGradient {
            centerX: glow.width / 2
            centerY: glow.width / 2
            centerRadius: glow.width / 2
            focalX: centerX
            focalY: centerY
            GradientStop { position: 0; color: Colors.withAlpha(glow.color, glow.strength) }
            GradientStop { position: 0.45; color: Colors.withAlpha(glow.color, glow.strength * 0.4) }
            GradientStop { position: 1; color: Colors.withAlpha(glow.color, 0) }
        }

        PathAngleArc {
            centerX: glow.width / 2
            centerY: glow.width / 2
            radiusX: glow.width / 2
            radiusY: glow.width / 2
            sweepAngle: 360
        }
    }
}
