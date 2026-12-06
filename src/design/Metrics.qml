pragma Singleton

import QtQuick

// Spacing, radii and control sizes. Feature code should not invent these.
// Legacy `spacing*` aliases are retained so the ported expressive layouts can
// use the same constants as the original implementation.
QtObject {
    id: metrics

    readonly property int xs: 4
    readonly property int sm: 8
    readonly property int md: 12
    readonly property int lg: 16
    readonly property int xl: 24
    readonly property int xxl: 32

    readonly property int spacingXs: xs
    readonly property int spacingSm: sm
    readonly property int spacingMd: md
    readonly property int spacingLg: lg
    readonly property int spacingXl: xl

    readonly property int listOuterInset: spacingMd
    readonly property int listItemInset: spacingLg
    readonly property int listLeadingIconSize: 24
    readonly property int listItemContentGap: spacingMd
    readonly property int listSectionHeaderInset: listItemInset

    readonly property int radiusSm: 8
    readonly property int radiusMd: 12
    readonly property int radiusLg: 20
    readonly property int radiusXl: 24
    readonly property int radiusFull: 999

    readonly property int controlSm: 32
    readonly property int controlMd: 40
    readonly property int controlLg: 48
    readonly property int listRowSm: 48
    readonly property int listRowMd: 56
    readonly property int listRowLg: 72
    readonly property int iconSm: 18
    readonly property int iconMd: 24
    readonly property int iconLg: 32

    readonly property int panelGap: 6
    readonly property int panelMaxWidth: 420
    readonly property int panelMaxHeight: 620
}
