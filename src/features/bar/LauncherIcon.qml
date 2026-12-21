import QtQuick
import Quickshell
import qs.src.design.components
import qs.src.services.appicons
import qs.src.services.distro

Item {
    id: root

    property string mode: "default"
    property string customIcon: ""
    property color color: "#000000"
    property int iconSize: 20

    implicitWidth: root.iconSize
    implicitHeight: root.iconSize

    readonly property string source: {
        if (root.mode === "custom")
            return AppIconResolver.source(root.normalizedCustomIcon(root.customIcon), root.iconSize * 2);

        if (root.mode === "distro")
            return root.firstIconSource(DistroInfo.iconNames);

        return "";
    }

    function normalizedCustomIcon(value): string {
        const text = String(value ?? "").trim();
        if (text === "~")
            return String(Quickshell.env("HOME") ?? "");
        if (text.startsWith("~/"))
            return String(Quickshell.env("HOME") ?? "") + text.slice(1);
        return text;
    }

    function firstIconSource(names): string {
        for (const name of names) {
            const path = AppIconResolver.source(name, root.iconSize * 2);
            if (path.length > 0)
                return path;
        }
        return "";
    }

    M3Icon {
        anchors.centerIn: parent
        visible: iconImage.status !== Image.Ready
        name: "apps"
        size: root.iconSize
        color: root.color
    }

    Image {
        id: iconImage
        anchors.centerIn: parent
        width: root.iconSize
        height: root.iconSize
        source: root.source
        sourceSize.width: root.iconSize * 2
        sourceSize.height: root.iconSize * 2
        fillMode: Image.PreserveAspectFit
        asynchronous: true
        smooth: true
        visible: status === Image.Ready
    }
}
