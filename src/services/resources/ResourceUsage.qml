pragma Singleton

import QtQuick
import Quickshell.Io

// Polled CPU, memory, swap and disk usage for desktop widgets. The timer only
// runs while a widget is consuming the values, so an empty home screen costs
// nothing.
QtObject {
    id: root

    property real memoryTotal: 1
    property real memoryFree: 0
    readonly property real memoryUsedPercentage: root.memoryTotal > 0
        ? Math.max(0, Math.min(1, (root.memoryTotal - root.memoryFree) / root.memoryTotal))
        : 0

    property real swapTotal: 1
    property real swapFree: 0
    readonly property real swapUsedPercentage: root.swapTotal > 0
        ? Math.max(0, Math.min(1, (root.swapTotal - root.swapFree) / root.swapTotal))
        : 0

    property real cpuUsage: 0
    property var previousCpuStats: null

    property real diskTotal: 1
    property real diskUsed: 0
    readonly property real diskUsedPercentage: root.diskTotal > 0
        ? Math.max(0, Math.min(1, root.diskUsed / root.diskTotal))
        : 0

    property int consumers: 0
    property int updateInterval: 2000
    property int diskTick: 0

    function updateMemory(): void {
        const text = fileMeminfo.text();
        root.memoryTotal = Number(text.match(/MemTotal: *(\d+)/)?.[1] ?? 1);
        root.memoryFree = Number(text.match(/MemAvailable: *(\d+)/)?.[1] ?? 0);
        root.swapTotal = Number(text.match(/SwapTotal: *(\d+)/)?.[1] ?? 1);
        root.swapFree = Number(text.match(/SwapFree: *(\d+)/)?.[1] ?? 0);
    }

    function updateCpu(): void {
        const match = fileStat.text().match(/^cpu\s+(\d+)\s+(\d+)\s+(\d+)\s+(\d+)\s+(\d+)\s+(\d+)\s+(\d+)/);
        if (!match)
            return;
        const stats = match.slice(1).map(Number);
        const total = stats.reduce((sum, value) => sum + value, 0);
        const idle = stats[3];
        if (root.previousCpuStats) {
            const totalDiff = total - root.previousCpuStats.total;
            const idleDiff = idle - root.previousCpuStats.idle;
            root.cpuUsage = totalDiff > 0 ? Math.max(0, Math.min(1, 1 - idleDiff / totalDiff)) : 0;
        }
        root.previousCpuStats = { total: total, idle: idle };
    }

    function refreshAll(): void {
        fileMeminfo.reload();
        fileStat.reload();
        if (!diskProc.running)
            diskProc.running = true;
    }

    onConsumersChanged: {
        if (root.consumers > 0) {
            if (root.previousCpuStats === null)
                root.refreshAll();
        } else {
            root.previousCpuStats = null;
            root.diskTick = 0;
        }
    }

    property Timer pollTimer: Timer {
        interval: root.updateInterval
        running: root.consumers > 0
        repeat: true
        onTriggered: {
            fileMeminfo.reload();
            fileStat.reload();
            root.diskTick += 1;
            if (root.diskTick >= 30) {
                root.diskTick = 0;
                if (!diskProc.running)
                    diskProc.running = true;
            }
        }
    }

    property FileView fileMeminfo: FileView {
        path: "/proc/meminfo"
        onLoaded: root.updateMemory()
    }

    property FileView fileStat: FileView {
        path: "/proc/stat"
        onLoaded: root.updateCpu()
    }

    property Process diskProc: Process {
        command: ["df", "-k", "/"]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n");
                if (lines.length < 2)
                    return;
                const parts = lines[1].trim().split(/\s+/).map(Number);
                if (parts.length < 4)
                    return;
                root.diskTotal = parts[1];
                root.diskUsed = parts[2];
            }
        }
    }

    Component.onCompleted: {
        if (root.consumers > 0)
            root.refreshAll();
    }
}
