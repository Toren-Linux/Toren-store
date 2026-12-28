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
    readonly property var weeks: service ? service.weeks : []
    readonly property bool wallpaperColours: pluginApi?.pluginSettings?.colours === "wallpaper"
    readonly property bool light: Theme.cardTop.hslLightness > 0.5

    readonly property real cell: 11 * s
    readonly property real step: 14 * s
    readonly property real labelW: 32 * s
    readonly property var months: ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
    readonly property var weekdays: ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]

    // GitHub's own greens for a dark and a light page.
    readonly property var greens: light ? ["#9be9a8", "#40c463", "#30a14e", "#216e39"] : ["#0e4429", "#006d32", "#26a641", "#39d353"]
    function shade(level) {
        if (level === 0)
            return Qt.rgba(Theme.bright.r, Theme.bright.g, Theme.bright.b, 0.08);
        if (!wallpaperColours)
            return greens[level - 1];
        const ink = Qt.color(Scheme.role("primary", String(Theme.accent)));
        return Qt.rgba(ink.r, ink.g, ink.b, [0.3, 0.5, 0.75, 1][level - 1]);
    }

    readonly property var pointed: {
        if (!hover.hovered)
            return null;
        const week = weeks[Math.floor(hover.point.position.x / step)];
        return week?.find(day => day.weekday === Math.floor(hover.point.position.y / step)) ?? null;
    }
    function counted(n) {
        return n.toLocaleString(Qt.locale("en_US"), "f", 0) + (n === 1 ? " contribution" : " contributions");
    }
    // A date is written as it is, never moved by the time zone.
    function readable(date) {
        const part = date.split("-").map(Number);
        return part[2] + " " + months[part[1] - 1] + " " + part[0];
    }
    readonly property string status: {
        const problem = service ? service.problem : "";
        if (problem === "missing")
            return "Install github-cli to see your graph";
        if (problem === "signin")
            return "Run gh auth login in a terminal to sign in";
        if (!service || weeks.length === 0)
            return problem === "offline" ? "GitHub cannot be reached" : "Loading…";
        if (pointed)
            return counted(pointed.count) + " on " + weekdays[pointed.weekday] + " " + readable(pointed.date);
        return service.today + " today  ·  " + service.streak + " day streak" + (problem ? "  ·  offline" : "");
    }

    implicitWidth: labelW + 53 * step - (step - cell)
    implicitHeight: column.implicitHeight

    component Label: Text {
        color: Theme.dim
        font.family: Theme.font
        font.pixelSize: 11 * root.s
    }

    Column {
        id: column
        width: root.implicitWidth
        spacing: 8 * root.s

        Item {
            width: parent.width
            height: name.implicitHeight
            Label {
                id: name
                text: root.service?.login ? "@" + root.service.login : "GitHub"
                color: Theme.bright
                font.pixelSize: 14 * root.s
                font.weight: Font.DemiBold
                TapHandler {
                    enabled: !!root.service?.login
                    onTapped: Qt.openUrlExternally("https://github.com/" + root.service.login)
                }
            }
            Label {
                anchors.right: parent.right
                anchors.baseline: name.baseline
                visible: root.weeks.length > 0
                text: root.counted(root.service?.total ?? 0) + " in the last year"
            }
        }

        Item {
            width: parent.width
            height: 14 * root.s
            Repeater {
                model: root.weeks
                delegate: Label {
                    required property var modelData
                    required property int index
                    readonly property int month: Number(modelData[0].date.split("-")[1])
                    readonly property int before: index > 0 ? Number(root.weeks[index - 1]?.[0].date.split("-")[1]) : 0
                    // The first month needs room before the next one's name.
                    visible: month !== before && index < root.weeks.length - 2
                        && (index > 0 || Number(root.weeks[Math.min(3, root.weeks.length - 1)]?.[0].date.split("-")[1]) === month)
                    x: root.labelW + index * root.step
                    text: root.months[month - 1]
                }
            }
        }

        Item {
            width: parent.width
            height: 7 * root.step - (root.step - root.cell)

            Repeater {
                model: [1, 3, 5]
                delegate: Label {
                    required property int modelData
                    y: modelData * root.step + (root.cell - height) / 2
                    text: root.weekdays[modelData]
                }
            }

            Item {
                x: root.labelW
                width: 53 * root.step
                height: parent.height

                HoverHandler {
                    id: hover
                }

                Repeater {
                    model: root.weeks
                    delegate: Item {
                        id: week
                        required property var modelData
                        required property int index
                        x: index * root.step
                        Repeater {
                            model: week.modelData
                            delegate: Rectangle {
                                required property var modelData
                                y: modelData.weekday * root.step
                                width: root.cell
                                height: root.cell
                                radius: 2.5 * root.s
                                color: root.shade(modelData.level)
                                border.width: root.pointed?.date === modelData.date ? 1 : 0
                                border.color: Theme.bright
                            }
                        }
                    }
                }
            }
        }

        Item {
            width: parent.width
            height: legend.height
            Label {
                anchors.verticalCenter: parent.verticalCenter
                text: root.status
            }
            Row {
                id: legend
                anchors.right: parent.right
                spacing: 3 * root.s
                Label {
                    text: "Less "
                }
                Repeater {
                    model: 5
                    delegate: Rectangle {
                        required property int index
                        anchors.verticalCenter: parent.verticalCenter
                        width: root.cell
                        height: root.cell
                        radius: 2.5 * root.s
                        color: root.shade(index)
                    }
                }
                Label {
                    text: " More"
                }
            }
        }
    }
}
