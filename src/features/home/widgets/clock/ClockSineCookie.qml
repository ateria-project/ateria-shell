import QtQuick
import QtQuick.Shapes
import qs.src.design

// Port of end4's SineCookie: a sine-modulated circle used as an alternative
// cookie outline.
Item {
    id: root

    property real sides: 12
    property int implicitSize: 100
    property real amplitude: implicitSize / 50
    property int renderPoints: 360
    property color color: "#605790"
    property alias strokeWidth: shapePath.strokeWidth
    property bool constantlyRotate: false
    property real shapeRotation: 0

    implicitWidth: implicitSize
    implicitHeight: implicitSize

    NumberAnimation on shapeRotation {
        running: root.constantlyRotate
        loops: Animation.Infinite
        from: 0
        to: 360
        duration: 120000
        easing.type: Easing.Linear
    }

    Behavior on sides {
        NumberAnimation {
            duration: Motion.scaled(200)
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Motion.expressiveDefaultEffectsCurve
        }
    }

    Shape {
        id: shape
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            id: shapePath
            strokeWidth: 0
            fillColor: root.color
            pathHints: ShapePath.PathSolid & ShapePath.PathNonIntersecting

            PathPolyline {
                property var pointsList: {
                    const points = [];
                    const centerX = shape.width / 2;
                    const centerY = shape.height / 2;
                    const steps = root.renderPoints;
                    const radius = root.implicitSize / 2 - root.amplitude;
                    for (let index = 0; index <= steps; index++) {
                        const angle = (index / steps) * 2 * Math.PI;
                        const rotatedAngle = angle * root.sides + Math.PI / 2 + (root.shapeRotation * root.constantlyRotate);
                        const wave = Math.sin(rotatedAngle) * root.amplitude;
                        points.push(Qt.point(Math.cos(angle) * (radius + wave) + centerX,
                            Math.sin(angle) * (radius + wave) + centerY));
                    }
                    return points;
                }
                path: pointsList
            }
        }
    }
}
