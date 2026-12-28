pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.PluginKit.Singletons

Item {
    id: root

    // The host sets these.
    property var pluginApi
    property bool active: false
    property string density: "full"
    property real s: 1

    readonly property var service: pluginApi ? pluginApi.mainInstance : null
    readonly property bool showTemp: pluginApi?.pluginSettings?.showTemp ?? true
    readonly property color ink: Scheme.role("primary", String(Theme.accent))

    implicitWidth: 300 * s
    implicitHeight: column.implicitHeight

    component Label: Text {
        color: Theme.dim
        font.family: Theme.font
        font.pixelSize: 12 * root.s
    }
    component Meter: Column {
        id: meter
        property string name
        property string value
        property real part: 0
        width: column.width
        spacing: 5 * root.s
        Item {
            width: parent.width
            height: title.implicitHeight
            Label {
                id: title
                text: meter.name
            }
            Label {
                anchors.right: parent.right
                color: Theme.bright
                text: meter.value
            }
        }
        Rectangle {
            width: parent.width
            height: 6 * root.s
            radius: height / 2
            color: Theme.hair
            Rectangle {
                width: parent.width * Math.max(0, Math.min(1, meter.part))
                height: parent.height
                radius: height / 2
                color: root.ink
            }
        }
    }

    Column {
        id: column
        width: root.implicitWidth
        spacing: 12 * root.s

        Item {
            width: parent.width
            height: heading.implicitHeight
            Label {
                id: heading
                text: "System"
                color: Theme.bright
                font.pixelSize: 14 * root.s
                font.weight: Font.DemiBold
            }
            Label {
                anchors {
                    left: heading.right
                    leftMargin: 10 * root.s
                    baseline: heading.baseline
                }
                text: "Open monitor"
                font.underline: over.hovered
                HoverHandler {
                    id: over
                    cursorShape: Qt.PointingHandCursor
                }
                TapHandler {
                    onTapped: Quickshell.execDetached(["toren-sysmon", "ui"])
                }
            }
        }

        // The processor over the last minute or so.
        Row {
            height: 44 * root.s
            spacing: 2 * root.s
            Repeater {
                model: 32
                delegate: Item {
                    required property int index
                    readonly property int load: root.service?.history[root.service.history.length - 32 + index] ?? 0
                    width: (column.width - 31 * 2 * root.s) / 32
                    height: 44 * root.s
                    Rectangle {
                        anchors.bottom: parent.bottom
                        width: parent.width
                        height: Math.max(2 * root.s, parent.height * parent.load / 100)
                        radius: 1.5 * root.s
                        color: root.ink
                        opacity: 0.35 + 0.65 * parent.load / 100
                    }
                }
            }
        }

        Meter {
            name: "Processor"
            value: (root.service?.cpuPercent ?? 0) + "%" + (root.showTemp && root.service?.cpuTemp > 0 ? "  ·  " + root.service.cpuTemp + "°C" : "")
            part: (root.service?.cpuPercent ?? 0) / 100
        }
        Meter {
            name: "Memory"
            value: (root.service?.memUsed ?? 0).toFixed(1) + " of " + (root.service?.memTotal ?? 0).toFixed(1) + " GB"
            part: (root.service?.memPercent ?? 0) / 100
        }
    }
}
