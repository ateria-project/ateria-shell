.pragma library

// Cookie-shape geometry for the clock. Known side counts reuse the exact
// Material shape polygons; other counts build the same rounded star end4's
// MaterialCookie uses.
.import "../../components/shapes/shapes/rounded-polygon.js" as RoundedPolygon
.import "../../components/shapes/shapes/corner-rounding.js" as CornerRounding
.import "../../components/shapes/geometry/offset.js" as Offset
.import "../../components/shapes/material-shapes.js" as MaterialShapes

var _cache = {}

function cookie(sides) {
    const key = String(sides);
    if (_cache[key])
        return _cache[key];

    let polygon;
    switch (Number(sides)) {
    case 0:
    case 1:
        polygon = MaterialShapes.getCircle();
        break;
    case 4:
        polygon = MaterialShapes.getCookie4Sided();
        break;
    case 6:
        polygon = MaterialShapes.getCookie6Sided();
        break;
    case 7:
        polygon = MaterialShapes.getCookie7Sided();
        break;
    case 9:
        polygon = MaterialShapes.getCookie9Sided();
        break;
    case 12:
        polygon = MaterialShapes.getCookie12Sided();
        break;
    default: {
        const count = Math.max(3, Math.round(Number(sides) || 12));
        const rounding = new CornerRounding.CornerRounding((count < 17 ? 1.5 : 1.1) / Math.max(count, 1));
        polygon = RoundedPolygon.RoundedPolygon.star(count, 1, 0.8, rounding)
            .transformed((x, y) => MaterialShapes.rotate30.map(new Offset.Offset(x, y)))
            .normalized();
        break;
    }
    }

    _cache[key] = polygon;
    return polygon;
}
