pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "DistroInfo.js" as DistroInfoParser

Singleton {
    id: root

    property string identifier: ""
    property string logo: ""
    property string idLike: ""

    readonly property var iconNames: DistroInfoParser.iconNames({
        "ID": root.identifier,
        "LOGO": root.logo,
        "ID_LIKE": root.idLike
    })

    function apply(text): void {
        const values = DistroInfoParser.parse(text);
        root.identifier = String(values.ID ?? "");
        root.logo = String(values.LOGO ?? "");
        root.idLike = String(values.ID_LIKE ?? "");
    }

    FileView {
        id: osReleaseView

        path: "/etc/os-release"
        watchChanges: false
        printErrors: false
        onLoaded: root.apply(osReleaseView.text())
    }
}
