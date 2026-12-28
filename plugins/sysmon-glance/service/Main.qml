import QtQuick
import Quickshell.Io

// Reads the kernel's own files; it starts no program after the first moment.
Item {
    id: svc

    property var pluginApi
    readonly property int seconds: Math.max(1, pluginApi?.pluginSettings?.pollIntervalSec ?? 2)

    onPluginApiChanged: {
        if (pluginApi)
            findSensor.exec([pluginApi.pluginDir + "/bin/cpu-sensor"]);
    }

    property int cpuPercent: 0
    property int memPercent: 0
    property real memUsed: 0 // GiB
    property real memTotal: 0
    property int cpuTemp: 0
    property var history: [] // the last minute or so of cpuPercent
    property var before: null

    function readCpu(text) {
        const spent = text.split("\n", 1)[0].trim().split(/\s+/).slice(1, 9).map(Number);
        const now = { all: spent.reduce((a, b) => a + b, 0), idle: spent[3] + spent[4] };
        if (svc.before && now.all > svc.before.all) {
            svc.cpuPercent = Math.round(100 * (1 - (now.idle - svc.before.idle) / (now.all - svc.before.all)));
            svc.history = svc.history.concat(svc.cpuPercent).slice(-32);
        }
        svc.before = now;
    }
    function readMemory(text) {
        const kib = name => Number(new RegExp("^" + name + ":\\s+(\\d+)", "m").exec(text)?.[1] ?? 0);
        svc.memTotal = kib("MemTotal") / 1048576;
        svc.memUsed = svc.memTotal - kib("MemAvailable") / 1048576;
        svc.memPercent = svc.memTotal > 0 ? Math.round(100 * svc.memUsed / svc.memTotal) : 0;
    }

    FileView {
        id: cpu
        path: "/proc/stat"
        onLoaded: svc.readCpu(text())
    }
    FileView {
        id: memory
        path: "/proc/meminfo"
        onLoaded: svc.readMemory(text())
    }
    FileView {
        id: heat
        printErrors: false
        onLoaded: svc.cpuTemp = Math.round(Number(text()) / 1000)
    }

    Process {
        id: findSensor
        stdout: StdioCollector {
            onStreamFinished: heat.path = text.trim()
        }
    }

    Timer {
        interval: svc.seconds * 1000
        running: true
        repeat: true
        onTriggered: {
            cpu.reload();
            memory.reload();
            if (heat.path)
                heat.reload();
        }
    }
}
