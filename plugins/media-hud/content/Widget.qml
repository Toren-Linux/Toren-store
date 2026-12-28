pragma ComponentBehavior: Bound

import QtQuick
import qs.PluginKit.Singletons

Item {
    id: root

    // The host sets these.
    property var pluginApi
    property bool active: false
    property string density: "full"
    property real s: 1

    readonly property var service: pluginApi ? pluginApi.mainInstance : null
    readonly property bool some: !!service?.player
    readonly property bool showArtist: pluginApi?.pluginSettings?.showArtist ?? true

    function clock(seconds) {
        const whole = Math.max(0, Math.floor(seconds));
        return Math.floor(whole / 60) + ":" + String(whole % 60).padStart(2, "0");
    }

    implicitWidth: 340 * s
    implicitHeight: 104 * s

    component Label: Text {
        color: Theme.dim
        font.family: Theme.font
        font.pixelSize: 11 * root.s
        elide: Text.ElideRight
    }
    component Knob: Item {
        id: knob
        property string glyph
        property bool usable: false
        signal pressed
        width: 30 * root.s
        height: 30 * root.s
        opacity: usable ? 1 : 0.35
        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: Theme.hair
            visible: over.hovered && knob.usable
        }
        Text {
            anchors.centerIn: parent
            text: knob.glyph
            color: Theme.bright
            font.family: "Material Symbols Rounded"
            font.pixelSize: 22 * root.s
        }
        HoverHandler {
            id: over
        }
        TapHandler {
            enabled: knob.usable
            onTapped: knob.pressed()
        }
    }

    Rectangle {
        id: cover
        width: parent.height
        height: parent.height
        radius: Theme.radius
        color: Theme.hair
        clip: true
        Text {
            anchors.centerIn: parent
            text: "music_note"
            color: Theme.dim
            font.family: "Material Symbols Rounded"
            font.pixelSize: 40 * root.s
        }
        Image {
            anchors.fill: parent
            source: root.service?.art ?? ""
            sourceSize: Qt.size(2 * width, 2 * height)
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
        }
    }

    Column {
        anchors {
            left: cover.right
            leftMargin: 14 * root.s
            right: parent.right
            verticalCenter: parent.verticalCenter
        }
        spacing: 3 * root.s

        Label {
            width: parent.width
            color: Theme.bright
            font.pixelSize: 15 * root.s
            font.weight: Font.DemiBold
            text: root.some ? (root.service.title || root.service.app) : "Nothing is playing"
        }
        Label {
            width: parent.width
            text: !root.some ? "Play something and it shows here" : root.showArtist && root.service.artist ? root.service.artist : root.service.app
        }
        Row {
            x: -6 * root.s
            spacing: 6 * root.s
            Knob {
                glyph: "skip_previous"
                usable: root.service?.player?.canGoPrevious ?? false
                onPressed: root.service.prevTrack()
            }
            Knob {
                glyph: root.service?.isPlaying ? "pause" : "play_arrow"
                usable: root.service?.player?.canTogglePlaying ?? false
                onPressed: root.service.togglePlay()
            }
            Knob {
                glyph: "skip_next"
                usable: root.service?.player?.canGoNext ?? false
                onPressed: root.service.nextTrack()
            }
        }
        Item {
            width: parent.width
            height: 12 * root.s
            visible: (root.service?.length ?? 0) > 0
            Rectangle {
                id: track
                anchors {
                    left: parent.left
                    right: times.left
                    rightMargin: 10 * root.s
                    verticalCenter: parent.verticalCenter
                }
                height: 4 * root.s
                radius: height / 2
                color: Theme.hair
                Rectangle {
                    width: parent.width * Math.min(1, (root.service?.position ?? 0) / Math.max(1, root.service?.length ?? 1))
                    height: parent.height
                    radius: height / 2
                    color: Scheme.role("primary", String(Theme.accent))
                }
            }
            Label {
                id: times
                anchors {
                    right: parent.right
                    verticalCenter: parent.verticalCenter
                }
                text: root.clock(root.service?.position ?? 0) + " / " + root.clock(root.service?.length ?? 0)
            }
        }
    }
}
