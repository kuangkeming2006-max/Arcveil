import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Window
import McOverlay 1.0

// Left Navigation Rail living in Catppuccin crust (Tier 1) with compact desktop
// proportions, M3 tonal active capsule, quick theme toggle, and session card.
Rectangle {
    required property var host
    signal routeRequested(string route)
    signal browseRequested()
    signal returnRequested()
    signal clearSelectionRequested()
    signal cancelAttachRequested()
    signal paneWidthRequested(real paneWidth)
    signal paneWidthCommitted()

    id: navigationRail
    width: host.navigationPaneWidth
    z: 2
    anchors.left: parent.left
    anchors.bottom: parent.bottom
    color: Theme.crust

    ColumnLayout {
        anchors.fill: parent
        anchors.leftMargin: Theme.s(12)
        anchors.rightMargin: Theme.s(12)
        anchors.topMargin: Theme.s(14)
        anchors.bottomMargin: Theme.s(12)
        spacing: Theme.s(12)

        // Compact brand bar (40x40px badge + wordmark + quick light/dark toggle)
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.s(10)

            Rectangle {
                Layout.preferredWidth: Theme.s(38)
                Layout.preferredHeight: Theme.s(38)
                radius: Theme.s(10)
                antialiasing: true
                color: Theme.accent

                Canvas {
                    id: brandCanvas
                    anchors.centerIn: parent
                    width: Theme.s(20)
                    height: Theme.s(20)
                    antialiasing: true
                    onPaint: {
                        const ctx = getContext("2d")
                        ctx.reset()
                        ctx.strokeStyle = Theme.onAccent.toString()
                        ctx.lineWidth = Math.max(2.0, width * 0.12)
                        ctx.lineCap = "round"
                        ctx.lineJoin = "round"
                        ctx.beginPath()
                        ctx.moveTo(width * 0.16, height * 0.84)
                        ctx.lineTo(width * 0.50, height * 0.14)
                        ctx.lineTo(width * 0.84, height * 0.84)
                        ctx.stroke()
                        ctx.beginPath()
                        ctx.moveTo(width * 0.30, height * 0.60)
                        ctx.lineTo(width * 0.70, height * 0.60)
                        ctx.stroke()
                    }
                    Connections {
                        target: Theme
                        function onThemeChanged() { brandCanvas.requestPaint() }
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.s(6)
                    Text {
                        text: "Arcveil"
                        color: Theme.text
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.sp(15)
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }
                    Rectangle {
                        Layout.preferredHeight: Theme.s(18)
                        Layout.preferredWidth: verBadgeText.implicitWidth + Theme.s(10)
                        radius: Theme.s(5)
                        color: Theme.tertiaryContainer
                        Text {
                            id: verBadgeText
                            anchors.centerIn: parent
                            text: MappingService.internalVersion
                            color: Theme.onTertiaryContainer
                            font.family: Theme.monoFontFamily
                            font.pixelSize: Theme.sp(10)
                            font.weight: Font.DemiBold
                        }
                    }
                }
                Text {
                    Layout.fillWidth: true
                    text: host.workspaceUnlocked ? "Session workspace" : "Process setup"
                    color: Theme.subtext0
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.sp(11.5)
                    elide: Text.ElideRight
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 1
            color: Theme.divider
        }

        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: Theme.s(16)

            Text {
                anchors.left: parent.left
                anchors.leftMargin: Theme.s(8)
                anchors.verticalCenter: parent.verticalCenter
                text: "DISCOVERY"
                opacity: host.workspaceUnlocked ? 0 : 1
                color: Theme.overlay0
                font.family: Theme.fontFamily
                font.pixelSize: Theme.sp(10.5)
                font.weight: Font.DemiBold
                font.letterSpacing: 0.9
                Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
            }
            Text {
                anchors.left: parent.left
                anchors.leftMargin: Theme.s(8)
                anchors.verticalCenter: parent.verticalCenter
                text: "WORKSPACE"
                opacity: host.workspaceUnlocked ? 1 : 0
                color: Theme.overlay0
                font.family: Theme.fontFamily
                font.pixelSize: Theme.sp(10.5)
                font.weight: Font.DemiBold
                font.letterSpacing: 0.9
                Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
            }
        }

        ListView {
            id: navigationList
            Layout.fillWidth: true
            Layout.fillHeight: true
            model: host.navigationItems
            spacing: Theme.s(4)
            interactive: contentHeight > height
            acceptedButtons: Qt.NoButton
            PageWheelHandler { scroller: navigationList }
            boundsBehavior: Flickable.StopAtBounds
            clip: true

            add: Transition {
                ParallelAnimation {
                    NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 200; easing.type: Easing.OutCubic }
                    NumberAnimation { property: "x"; from: -8; to: 0; duration: 200; easing.type: Easing.OutCubic }
                }
            }
            remove: Transition {
                ParallelAnimation {
                    NumberAnimation { property: "opacity"; to: 0; duration: 150; easing.type: Easing.OutCubic }
                    NumberAnimation { property: "x"; to: -8; duration: 150; easing.type: Easing.OutCubic }
                }
            }

            ScrollBar.vertical: ScrollBar {
                policy: navigationList.contentHeight > navigationList.height
                        ? ScrollBar.AsNeeded : ScrollBar.AlwaysOff
            }

            delegate: Item {
                required property int index
                required property var modelData
                readonly property bool isActive: host.activeRoute === modelData.route
                width: navigationList.width
                height: Theme.s(50)

                property real activeProgress: isActive ? 1.0 : 0.0
                property real hoverProgress: !isActive && navMouse.containsMouse && !navPill.suppressHoverUntilExit ? 1.0 : 0.0
                property real pressProgress: navMouse.pressed ? 1.0 : 0.0

                Behavior on activeProgress {
                    NumberAnimation {
                        duration: 190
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
                    id: navPill
                    anchors.fill: parent
                    radius: Theme.s(12)
                    antialiasing: true
                    color: "transparent"
                    scale: 1.0 - pressProgress * 0.018
                    transformOrigin: Item.Center
                    property bool suppressHoverUntilExit: false

                    // Active M3 Tonal Capsule
                    Rectangle {
                        anchors.fill: parent
                        radius: navPill.radius
                        color: Theme.accentContainer
                        opacity: activeProgress
                        border.width: activeProgress > 0.05 ? 1 : 0
                        border.color: Theme.withAlpha(Theme.accent, Theme.dark ? 0.32 : 0.22)
                    }

                    // Expanding pill accent bar on left edge
                    Rectangle {
                        anchors.left: parent.left
                        anchors.leftMargin: Theme.s(4)
                        anchors.verticalCenter: parent.verticalCenter
                        width: Theme.s(3)
                        height: Theme.s(20) * activeProgress
                        radius: width / 2
                        color: Theme.accent
                        opacity: activeProgress
                    }

                    // Hover state layer (8%)
                    Rectangle {
                        anchors.fill: parent
                        radius: navPill.radius
                        color: Theme.text
                        opacity: hoverProgress * 0.07 + pressProgress * 0.05
                    }

                    RippleEffect {
                        id: navRipple
                        anchors.fill: parent
                        rippleColor: Theme.accent
                        peakOpacity: 0.14
                        cornerRadius: navPill.radius
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Theme.s(12)
                        anchors.rightMargin: Theme.s(10)
                        spacing: Theme.s(10)

                        // Icon capsule
                        Rectangle {
                            Layout.preferredWidth: Theme.s(32)
                            Layout.preferredHeight: Theme.s(32)
                            radius: Theme.s(9)
                            antialiasing: true
                            color: isActive ? Theme.accent : Theme.surface0

                            Behavior on color {
                                ColorAnimation { duration: 190; easing.type: Easing.OutCubic }
                            }

                            Text {
                                anchors.centerIn: parent
                                text: modelData.icon
                                color: isActive ? Theme.onAccent : Theme.subtext0
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.sp(15)
                                font.weight: Font.DemiBold
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0
                            Text {
                                Layout.fillWidth: true
                                text: modelData.label
                                color: isActive ? Theme.onAccentContainer : Theme.text
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.sp(13)
                                font.weight: isActive ? Font.DemiBold : Font.Medium
                                elide: Text.ElideRight
                            }
                            Text {
                                Layout.fillWidth: true
                                text: modelData.description
                                color: isActive ? Theme.accentMutedText : Theme.subtext0
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.sp(11)
                                elide: Text.ElideRight
                            }
                        }
                    }
                }

                MouseArea {
                    id: navMouse
                    objectName: "navigation_" + modelData.route
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onPressed: function(mouse) {
                        const point = mapToItem(navPill, mouse.x, mouse.y)
                        navRipple.burst(point.x, point.y)
                    }
                    onExited: navPill.suppressHoverUntilExit = false
                    onClicked: {
                        navPill.suppressHoverUntilExit = true
                        navigationRail.routeRequested(modelData.route)
                    }
                }
            }
        }

        // Bottom quick-theme row (Section 3.3A: quick light/dark toggle in rail footer)
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.s(6)

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: Theme.s(32)
                radius: Theme.s(10)
                color: themeQuickMouse.containsMouse ? Theme.surface0 : Theme.mantle
                border.width: 1
                border.color: Theme.divider
                Behavior on color { ColorAnimation { duration: 155; easing.type: Easing.OutCubic } }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Theme.s(10)
                    anchors.rightMargin: Theme.s(10)
                    spacing: Theme.s(6)
                    Text {
                        text: Theme.dark ? "☾" : "☀"
                        color: Theme.accent
                        font.pixelSize: Theme.sp(13)
                    }
                    Text {
                        Layout.fillWidth: true
                        text: Theme.flavor.charAt(0).toUpperCase() + Theme.flavor.slice(1)
                        color: Theme.text
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.sp(12)
                        font.weight: Font.Medium
                        elide: Text.ElideRight
                    }
                    Text {
                        text: Theme.dark ? "Light" : "Dark"
                        color: Theme.overlay0
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.sp(11)
                    }
                }

                MouseArea {
                    id: themeQuickMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: host.applyThemeTransition(function() {
                        AppSettings.darkTheme = !Theme.dark
                    })
                }
            }
        }

        // Session summary card in mantle (Tier 2)
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: host.hasSelectedProcess ? Theme.s(118) : Theme.s(74)
            radius: Theme.s(12)
            antialiasing: true
            color: Theme.mantle
            border.width: 1
            border.color: host.hasSelectedProcess
                          ? Theme.withAlpha(Theme.accent, 0.35)
                          : Theme.divider

            Behavior on Layout.preferredHeight {
                NumberAnimation {
                    duration: 220
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
                }
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: Theme.s(12)
                spacing: Theme.s(6)

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.s(6)
                    Rectangle {
                        Layout.preferredWidth: Theme.s(7)
                        Layout.preferredHeight: Theme.s(7)
                        radius: width / 2
                        color: OverlayManager.rendererActive ? Theme.green
                               : (OverlayManager.attached || OverlayManager.busy
                                  ? Theme.yellow
                                  : (host.hasSelectedProcess ? Theme.accent : Theme.overlay0))
                    }
                    Text {
                        Layout.fillWidth: true
                        text: OverlayManager.rendererActive ? "OVERLAY LIVE"
                              : (OverlayManager.attached ? "AGENT READY"
                                 : (OverlayManager.busy ? "ATTACHING"
                                    : (host.hasSelectedProcess ? "SELECTED" : "IDLE")))
                        color: OverlayManager.rendererActive ? Theme.green
                               : (OverlayManager.attached || OverlayManager.busy
                                  ? Theme.yellow : Theme.subtext0)
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.sp(10)
                        font.weight: Font.Bold
                        font.letterSpacing: 0.7
                    }
                }

                Text {
                    Layout.fillWidth: true
                    text: host.hasSelectedProcess
                          ? host.activeTargetTitle
                          : "Select a Java process to begin."
                    color: Theme.text
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.sp(host.hasSelectedProcess ? 12.5 : 11.5)
                    font.weight: host.hasSelectedProcess ? Font.DemiBold : Font.Normal
                    elide: Text.ElideRight
                }

                RowLayout {
                    Layout.fillWidth: true
                    visible: host.hasSelectedProcess
                    spacing: Theme.s(4)
                    Text {
                        Layout.fillWidth: true
                        text: "PID " + host.activeTargetPid
                        color: Theme.overlay0
                        font.family: Theme.monoFontFamily
                        font.pixelSize: Theme.sp(11)
                    }
                    MaterialButton {
                        compact: true
                        variant: host.injectionInProgress ? "tonal_danger" : "tonal"
                        text: host.injectionInProgress ? "Cancel"
                              : (host.sessionAvailable ? (host.browsingProcesses ? "Return" : "Browse") : "Clear")
                        onClicked: {
                            if (host.injectionInProgress) navigationRail.cancelAttachRequested()
                            else if (host.sessionAvailable) {
                                if (host.browsingProcesses) navigationRail.returnRequested()
                                else navigationRail.browseRequested()
                            } else {
                                if (OverlayManager.busy) navigationRail.cancelAttachRequested()
                                else navigationRail.clearSelectionRequested()
                            }
                        }
                    }
                }
            }
        }
    }

    // Smooth resize handle straddling the rail right edge
    MouseArea {
        id: navigationResizeHandle
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.right: parent.right
        anchors.rightMargin: -5
        width: 10
        z: 20
        hoverEnabled: true
        cursorShape: Qt.SizeHorCursor
        preventStealing: true

        property real pressWindowX: 0
        property real pressPaneWidth: host.requestedNavigationPaneWidth

        onPressed: function(mouse) {
            pressWindowX = mapToItem(host.contentItem, mouse.x, mouse.y).x
            pressPaneWidth = host.navigationPaneWidth
        }
        onPositionChanged: function(mouse) {
            if (!pressed) return
            const windowX = mapToItem(host.contentItem, mouse.x, mouse.y).x
            navigationRail.paneWidthRequested(Math.max(
                        host.minimumNavigationPaneWidth,
                        Math.min(host.maximumNavigationPaneWidth,
                                 pressPaneWidth + windowX - pressWindowX)))
        }
        onReleased: navigationRail.paneWidthCommitted()
        onCanceled: navigationRail.paneWidthCommitted()
        onDoubleClicked: navigationRail.paneWidthRequested(host.defaultNavigationPaneWidth)

        ToolTip.visible: containsMouse
        ToolTip.delay: 450
        ToolTip.text: "Drag to resize · Double-click to reset"

        Rectangle {
            anchors.centerIn: parent
            width: navigationResizeHandle.pressed ? 3 : 2
            height: navigationResizeHandle.containsMouse ? 44 : 24
            radius: width / 2
            color: navigationResizeHandle.containsMouse ? Theme.accent : Theme.divider
            opacity: navigationResizeHandle.containsMouse ? 0.9 : 0.45

            Behavior on height {
                NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
            }
            Behavior on color { ColorAnimation { duration: 155; easing.type: Easing.OutCubic } }
            Behavior on opacity { NumberAnimation { duration: 155; easing.type: Easing.OutCubic } }
        }
    }
}
