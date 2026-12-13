import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import McOverlay 1.0

// High-density Catppuccin x M3 Process Card:
// - 12px radius, 1px hairline border, NO heavy drop shadow
// - Deterministic SHA-256 multi-color avatar box (38x38, radius 10px)
// - Compact 20px semantic status badge (WINDOW READY / HEADLESS)
// - Bidirectional interruptible hover/press/expand animations
Item {
    id: root

    property int processPid: 0
    property string executableName: "javaw.exe"
    property string executablePath: ""
    property string windowTitle: "Java process"
    property string memoryText: "Unavailable"
    property bool hasWindow: false
    property bool selected: false
    property bool sessionProcess: false
    property bool titleExpanded: false
    property int entryDelay: 0
    property color primaryColor: Theme.accent
    property color surfaceColor: Theme.base
    property color textColor: Theme.text
    property color secondaryTextColor: Theme.subtext0

    readonly property int collapsedHeight: Theme.sp(136)
    readonly property bool titleExpandable: titleOverflowDetected
    readonly property int expandedHeight: collapsedHeight + Math.ceil(
                                              Math.max(0,
                                                       titleExpandedMeasure.paintedHeight
                                                       - titleLineMetric.paintedHeight))
    property bool titleOverflowDetected: false
    property real hoverProgress: cardMouse.containsMouse ? 1.0 : 0.0
    property real pressProgress: cardMouse.pressed ? 1.0 : 0.0
    readonly property string avatarKey: windowTitle + "#" + processPid
    readonly property string shortExecPath: {
        if (!executablePath) return executableName
        const parts = executablePath.replace(/\\/g, "/").split("/")
        return parts.length >= 2 ? parts[parts.length - 2] + "/" + parts[parts.length - 1] : executablePath
    }

    signal selectRequested(int pid)
    signal attachRequested(int pid)

    implicitHeight: titleExpanded ? expandedHeight : collapsedHeight
    height: implicitHeight
    opacity: 0
    scale: 1.0 - pressProgress * 0.015
    transformOrigin: Item.Center
    activeFocusOnTab: true

    Accessible.role: Accessible.ListItem
    Accessible.name: windowTitle + ", PID " + processPid

    transform: Translate { id: entryTranslation; y: 10 }

    function refreshTitleOverflow() {
        if (!titleExpanded)
            titleOverflowDetected = titleLabel.truncated
    }

    function toggleTitleExpanded() {
        if (titleExpanded || titleExpandable)
            titleExpanded = !titleExpanded
    }

    onWindowTitleChanged: {
        titleExpanded = false
        titleOverflowDetected = false
        Qt.callLater(refreshTitleOverflow)
    }

    onTitleExpandedChanged: {
        if (!titleExpanded)
            Qt.callLater(refreshTitleOverflow)
    }

    Behavior on height {
        NumberAnimation {
            duration: 220
            easing.type: Easing.BezierSpline
            easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
        }
    }
    Behavior on hoverProgress {
        NumberAnimation {
            duration: 155
            easing.type: Easing.BezierSpline
            easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
        }
    }
    Behavior on pressProgress {
        NumberAnimation {
            duration: 115
            easing.type: Easing.BezierSpline
            easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
        }
    }

    Rectangle {
        id: card
        anchors.fill: parent
        radius: Theme.s(12)
        antialiasing: true
        color: root.selected ? Theme.accentContainer : Theme.base
        border.width: root.selected ? 1.5 : 1
        border.color: root.selected
                      ? Theme.accent
                      : (root.hoverProgress > 0.1 ? Theme.surface2 : Theme.divider)
        clip: true

        Behavior on color { ColorAnimation { duration: 180; easing.type: Easing.OutCubic } }
        Behavior on border.color { ColorAnimation { duration: 160; easing.type: Easing.OutCubic } }

        // State layer overlay
        Rectangle {
            anchors.fill: parent
            radius: card.radius
            color: root.selected ? Theme.accent : Theme.text
            opacity: root.hoverProgress * 0.05 + root.pressProgress * 0.05
        }

        RippleEffect {
            id: ripple
            anchors.fill: parent
            rippleColor: Theme.accent
            peakOpacity: 0.12
            cornerRadius: card.radius
        }

        RowLayout {
            z: 1
            anchors.fill: parent
            anchors.margins: Theme.s(14)
            spacing: Theme.s(12)

            // Deterministic multi-color avatar box (Section 2.3 & 3.1)
            Rectangle {
                Layout.preferredWidth: Theme.s(38)
                Layout.preferredHeight: Theme.s(38)
                Layout.alignment: Qt.AlignTop
                radius: Theme.s(10)
                antialiasing: true
                color: root.selected ? Theme.accent : Theme.avatarBg(root.avatarKey)

                Behavior on color { ColorAnimation { duration: 180; easing.type: Easing.OutCubic } }

                Text {
                    anchors.centerIn: parent
                    text: root.windowTitle.length > 0 ? root.windowTitle.charAt(0).toUpperCase() : "J"
                    color: root.selected ? Theme.onAccent : Theme.avatarFg(root.avatarKey)
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.sp(16)
                    font.weight: Font.Bold
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: Theme.s(4)

                RowLayout {
                    id: titleRow
                    Layout.fillWidth: true
                    spacing: Theme.s(6)

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: Theme.s(3)

                        Text {
                            id: titleLabel
                            Layout.fillWidth: true
                            text: root.windowTitle
                            color: root.selected ? Theme.onAccentContainer : Theme.text
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.sp(14)
                            font.weight: Font.DemiBold
                            wrapMode: root.titleExpanded ? Text.Wrap : Text.NoWrap
                            elide: root.titleExpanded ? Text.ElideNone : Text.ElideRight
                            maximumLineCount: root.titleExpanded ? 2147483647 : 1

                            onTruncatedChanged: root.refreshTitleOverflow()
                            onWidthChanged: Qt.callLater(root.refreshTitleOverflow)
                            Component.onCompleted: Qt.callLater(root.refreshTitleOverflow)
                        }

                        Rectangle {
                            id: titleToggle
                            Layout.preferredWidth: titleToggleLabel.implicitWidth + Theme.s(14)
                            Layout.preferredHeight: Theme.s(20)
                            visible: root.titleExpanded || root.titleExpandable
                            radius: Theme.s(5)
                            color: titleToggleMouse.containsMouse ? Theme.hoverOverlay : Theme.surface0
                            border.width: 1
                            border.color: root.titleExpanded ? Theme.accent : Theme.divider
                            activeFocusOnTab: visible

                            Accessible.role: Accessible.Button
                            Accessible.name: root.titleExpanded
                                             ? "Collapse full process window title"
                                             : "Expand full process window title"

                            Text {
                                id: titleToggleLabel
                                anchors.centerIn: parent
                                text: root.titleExpanded ? "Less −" : "More +"
                                color: Theme.accent
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.sp(10)
                                font.weight: Font.DemiBold
                            }

                            MouseArea {
                                id: titleToggleMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.toggleTitleExpanded()
                            }
                        }
                    }

                    // Compact 20px semantic status badge (Section 3.1)
                    Rectangle {
                        id: statusBadge
                        Layout.preferredWidth: statusLabel.implicitWidth + Theme.s(12)
                        Layout.preferredHeight: Theme.s(20)
                        Layout.alignment: Qt.AlignTop
                        radius: Theme.s(5)
                        color: root.sessionProcess
                               ? Theme.tertiaryContainer
                               : (root.hasWindow ? Theme.greenContainer : Theme.surface0)

                        Text {
                            id: statusLabel
                            anchors.centerIn: parent
                            text: root.sessionProcess
                                  ? "ACTIVE"
                                  : (root.hasWindow ? "WINDOW" : "HEADLESS")
                            color: root.sessionProcess
                                   ? Theme.onTertiaryContainer
                                   : (root.hasWindow ? Theme.onGreenContainer : Theme.subtext0)
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.sp(10)
                            font.weight: Font.Bold
                            font.letterSpacing: 0.4
                        }
                    }
                }

                // Short path with full path in Tooltip (Section 3.3B)
                Text {
                    id: pathLabel
                    Layout.fillWidth: true
                    text: root.shortExecPath
                    color: root.selected ? Theme.accentMutedText : Theme.subtext0
                    font.family: Theme.monoFontFamily
                    font.pixelSize: Theme.sp(11)
                    elide: Text.ElideMiddle
                    maximumLineCount: 1

                    ToolTip.visible: pathHover.hovered && root.executablePath.length > 0
                    ToolTip.delay: 400
                    ToolTip.text: root.executablePath
                    HoverHandler { id: pathHover }
                }

                Item { Layout.fillHeight: true }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.s(8)

                    Text {
                        text: "PID " + root.processPid
                        color: root.selected ? Theme.accentMutedText : Theme.overlay0
                        font.family: Theme.monoFontFamily
                        font.pixelSize: Theme.sp(11.5)
                        font.weight: Font.Medium
                    }

                    Rectangle {
                        Layout.preferredWidth: 3
                        Layout.preferredHeight: 3
                        radius: 2
                        color: Theme.divider
                    }

                    Text {
                        text: root.memoryText
                        color: root.selected ? Theme.accentMutedText : Theme.overlay0
                        font.family: Theme.monoFontFamily
                        font.pixelSize: Theme.sp(11.5)
                        font.weight: Font.Medium
                    }

                    Item { Layout.fillWidth: true }

                    MaterialButton {
                        compact: true
                        variant: root.sessionProcess ? "filled" : "tonal"
                        text: root.sessionProcess ? "Return" : "Attach"
                        enabled: root.hasWindow
                        onClicked: root.attachRequested(root.processPid)
                    }
                }
            }
        }

        MouseArea {
            id: cardMouse
            z: 0
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onPressed: function(mouse) {
                root.forceActiveFocus()
                ripple.burst(mouse.x, mouse.y)
            }
            onClicked: root.selectRequested(root.processPid)
        }
    }

    Text {
        id: titleLineMetric
        visible: false
        text: "Ag"
        font: titleLabel.font
    }

    Text {
        id: titleExpandedMeasure
        visible: false
        width: Math.max(1, titleLabel.width)
        text: root.windowTitle
        font: titleLabel.font
        wrapMode: Text.Wrap
    }

    SequentialAnimation {
        id: entryAnimation
        PauseAnimation { duration: Math.max(0, root.entryDelay) }
        ParallelAnimation {
            NumberAnimation {
                target: root
                property: "opacity"
                from: 0
                to: 1
                duration: 200
                easing.type: Easing.BezierSpline
                easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
            }
            NumberAnimation {
                target: entryTranslation
                property: "y"
                from: 10
                to: 0
                duration: 200
                easing.type: Easing.BezierSpline
                easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
            }
        }
    }

    Component.onCompleted: entryAnimation.start()
}
