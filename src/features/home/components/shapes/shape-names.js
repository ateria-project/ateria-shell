.pragma library

// Name-based dispatch into the Material shape library. Widgets store shape
// names as plain strings, so this avoids depending on QML enum identity
// across files while using the exact same polygons as MaterialShape's enum.
.import "material-shapes.js" as MaterialShapes

function polygonFor(name) {
    switch (String(name ?? "")) {
    case "Circle": return MaterialShapes.getCircle();
    case "Square": return MaterialShapes.getSquare();
    case "Slanted": return MaterialShapes.getSlanted();
    case "Arch": return MaterialShapes.getArch();
    case "Fan": return MaterialShapes.getFan();
    case "Arrow": return MaterialShapes.getArrow();
    case "SemiCircle": return MaterialShapes.getSemiCircle();
    case "Oval": return MaterialShapes.getOval();
    case "Pill": return MaterialShapes.getPill();
    case "Triangle": return MaterialShapes.getTriangle();
    case "Diamond": return MaterialShapes.getDiamond();
    case "ClamShell": return MaterialShapes.getClamShell();
    case "Pentagon": return MaterialShapes.getPentagon();
    case "Gem": return MaterialShapes.getGem();
    case "Sunny": return MaterialShapes.getSunny();
    case "VerySunny": return MaterialShapes.getVerySunny();
    case "Cookie4Sided": return MaterialShapes.getCookie4Sided();
    case "Cookie6Sided": return MaterialShapes.getCookie6Sided();
    case "Cookie7Sided": return MaterialShapes.getCookie7Sided();
    case "Cookie9Sided": return MaterialShapes.getCookie9Sided();
    case "Cookie12Sided": return MaterialShapes.getCookie12Sided();
    case "Ghostish": return MaterialShapes.getGhostish();
    case "Clover4Leaf": return MaterialShapes.getClover4Leaf();
    case "Clover8Leaf": return MaterialShapes.getClover8Leaf();
    case "Burst": return MaterialShapes.getBurst();
    case "SoftBurst": return MaterialShapes.getSoftBurst();
    case "Boom": return MaterialShapes.getBoom();
    case "SoftBoom": return MaterialShapes.getSoftBoom();
    case "Flower": return MaterialShapes.getFlower();
    case "Puffy": return MaterialShapes.getPuffy();
    case "PuffyDiamond": return MaterialShapes.getPuffyDiamond();
    case "PixelCircle": return MaterialShapes.getPixelCircle();
    case "PixelTriangle": return MaterialShapes.getPixelTriangle();
    case "Bun": return MaterialShapes.getBun();
    case "Heart": return MaterialShapes.getHeart();
    default: return MaterialShapes.getCookie4Sided();
    }
}
