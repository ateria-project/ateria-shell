import QtCore
import QtQuick
import qs.platform.settings
pragma Singleton

QtObject {
    id: root

    readonly property string defaultFolder: decodeURIComponent(String(StandardPaths.writableLocation(StandardPaths.PicturesLocation)).replace(/^file:\/\//, "")) + "/Wallpapers/"
    readonly property var schema: ({
        "folder": {
            "type": "string",
            "defaultValue": root.defaultFolder,
            "label": qsTr("Wallpaper folder"),
            "description": qsTr("The folder shown when choosing a wallpaper."),
            "group": "general",
            "order": 10
        },
        "selectedFile": {
            "type": "string",
            "defaultValue": "",
            "label": qsTr("Wallpaper"),
            "description": qsTr("The image file path used as the wallpaper."),
            "group": "general",
            "order": 20
        },
        "visualizer": {
            "type": "bool",
            "defaultValue": true,
            "label": qsTr("Audio visualizer"),
            "description": qsTr("Shows reactive audio bars along the bottom of the desktop. Requires Cava."),
            "group": "general",
            "order": 30
        }
    })
    readonly property string folder: SettingsService.value("wallpaper", "folder")
    readonly property string selectedFile: SettingsService.value("wallpaper", "selectedFile")
    readonly property bool visualizer: SettingsService.value("wallpaper", "visualizer") ?? true

    function setFolder(folder) {
        return SettingsService.setValue("wallpaper", "folder", folder);
    }

    function setSelectedFile(filePath) {
        return SettingsService.setValue("wallpaper", "selectedFile", filePath);
    }

    function setVisualizer(enabled) {
        return SettingsService.setValue("wallpaper", "visualizer", enabled);
    }

    function clearSelectedFile() {
        return SettingsService.reset("wallpaper", "selectedFile");
    }

}
