import QtQuick
import qs.src.design
import "../../components"
import "ClockShapes.js" as ClockShapes

// The cookie dial is a MaterialShape. Side counts that exist in the Material
// shape library resolve through ClockShapes to the exact same polygon; other
// counts (end4 defaults to 14) are built from the same rounded-star geometry
// end4's MaterialCookie used, so no style is lost.
MaterialShape {
    id: root

    property int sides: 14

    color: Theme.colors.primaryContainer
    implicitSize: 230
    roundedPolygon: ClockShapes.cookie(root.sides)
}
