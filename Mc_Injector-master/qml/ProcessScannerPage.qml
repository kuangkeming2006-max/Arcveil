import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Window
import McOverlay 1.0

Item {
    required property var host
    required property real workspaceWidth
    signal attachRequested(int pid)

    id: scannerPage
    property string queryText: ""
    property int filterMode: 0 // 0 = All, 1 = Windowed

    ColumnLayout {
        anchors.fill: parent
        anchors.leftMargin: Theme.s(20)
        anchors.rightMargin: Theme.s(20)
        anchors.topMargin: Theme.s(18)
        anchors.bottomMargin: Theme.s(14)
        spacing: Theme.s(12)

        // Compact high-density header bar
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.s(12)

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                RowLayout {
                    spacing: Theme.s(8)
                    Text {
                        text: "Process scanner"
                        color: Theme.text
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.sp(18)
                        font.weight: Font.DemiBold
                    }
                    Rectangle {
                        Layout.preferredHeight: Theme.s(20)
                        Layout.preferredWidth: countBadgeText.implicitWidth + Theme.s(12)
                        radius: Theme.s(5)
                        color: Theme.surface0
                        Text {
                            id: countBadgeText
                            anchors.centerIn: parent
                            text: ProcessScanner.count + (ProcessScanner.count === 1 ? " JVM" : " JVMs")
                            color: Theme.subtext0
                            font.family: Theme.monoFontFamily
                            font.pixelSize: Theme.sp(11)
                            font.weight: Font.Medium
                        }
                    }
                }
                Text {
                    text: "Select a running Java or Minecraft window to host the native overlay."
                    color: Theme.subtext0
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.sp(12.5)
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
            }

            MaterialButton {
                text: ProcessScanner.refreshing ? "Scanning…" : "Refresh"
                objectName: "scanRefreshButton"
                iconText: ProcessScanner.refreshing ? "" : "↻"
                variant: "tonal"
                enabled: !ProcessScanner.refreshing
                onClicked: ProcessScanner.refresh()
            }
        }

        // Compact filter & search toolbar
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.s(10)

            MaterialTextField {
                id: processFilterInput
                Layout.fillWidth: true
                searchMode: true
                placeholderText: "Filter by window title, executable, or PID…"
                onTextChanged: scannerPage.queryText = text.trim().toLowerCase()
            }

            M3SegmentedControl {
                Layout.preferredWidth: Theme.s(176)
                model: ["All", "Windowed"]
                currentIndex: scannerPage.filterMode
                onActivated: function(idx) { scannerPage.filterMode = idx }
            }
        }

        // Animated collapsible scan feedback strip (strictly bidirectional)
        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: host.scanFeedbackVisible ? Theme.s(30) : 0
            opacity: host.scanFeedbackVisible ? 1 : 0
            clip: true

            Behavior on Layout.preferredHeight {
                NumberAnimation {
                    duration: 220
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
                }
            }
            Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

            RowLayout {
                anchors.fill: parent
                spacing: Theme.s(12)
                Text {
                    text: ProcessScanner.statusMessage
                    color: Theme.subtext0
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.sp(12)
                    font.weight: Font.Medium
                    elide: Text.ElideRight
                }
                ScanIndicator {
                    Layout.fillWidth: true
                    Layout.maximumWidth: Theme.s(260)
                    running: ProcessScanner.refreshing
                    color: Theme.accent
                }
                Item { Layout.fillWidth: true }
            }
        }

        // Process grid container in mantle (Tier 2)
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: Theme.s(12)
            antialiasing: true
            color: Theme.mantle
            border.width: 1
            border.color: Theme.divider
            clip: true

            WheelPage {
                id: processGrid
                anchors.fill: parent
                anchors.margins: Theme.s(12)
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                property int columnCount: width >= 980 ? 3 : (width >= 600 ? 2 : 1)
                contentWidth: width
                contentHeight: processCardLayout.implicitHeight + Theme.s(12)

                ScrollBar.vertical: ScrollBar {
                    policy: ScrollBar.AsNeeded
                }

                GridLayout {
                    id: processCardLayout
                    x: Theme.s(4)
                    y: Theme.s(4)
                    width: processGrid.width - Theme.s(8)
                    columns: processGrid.columnCount
                    columnSpacing: Theme.s(12)
                    rowSpacing: Theme.s(12)

                    Repeater {
                        model: ProcessScanner

                        delegate: ProcessCard {
                            readonly property bool matchesQuery: {
                                if (scannerPage.filterMode === 1 && !model.hasWindow)
                                    return false
                                if (scannerPage.queryText.length === 0)
                                    return true
                                const hay = ((model.windowTitle || "") + " "
                                             + (model.executableName || "") + " "
                                             + (model.pid || "")).toLowerCase()
                                return hay.indexOf(scannerPage.queryText) >= 0
                            }
                            visible: matchesQuery
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignTop
                            Layout.preferredWidth: visible ? Math.floor(
                                (processCardLayout.width
                                 - processCardLayout.columnSpacing * (processCardLayout.columns - 1))
                                / processCardLayout.columns) : 0
                            Layout.minimumWidth: Layout.preferredWidth
                            Layout.maximumWidth: Layout.preferredWidth
                            Layout.preferredHeight: visible ? implicitHeight : 0
                            height: visible ? implicitHeight : 0
                            processPid: model.pid
                            executableName: model.executableName
                            executablePath: model.executablePath
                            windowTitle: model.windowTitle
                            memoryText: model.memoryText
                            hasWindow: model.hasWindow
                            selected: model.selected
                            entryDelay: Math.min(index, 8) * 35
                            primaryColor: host.primaryColor
                            surfaceColor: host.surfaceColor
                            textColor: host.textColor
                            secondaryTextColor: host.secondaryTextColor
                            sessionProcess: processPid === OverlayManager.targetPid
                                            && host.sessionAvailable
                            onSelectRequested: function(pid) { ProcessScanner.selectProcess(pid) }
                            onAttachRequested: function(pid) { scannerPage.attachRequested(pid) }
                        }
                    }
                }
            }

            // Section 4.6 Empty state kinetic typewriter hero
            ColumnLayout {
                anchors.centerIn: parent
                spacing: Theme.s(10)
                visible: ProcessScanner.count === 0 && !ProcessScanner.refreshing

                HeroTypewriter {
                    Layout.alignment: Qt.AlignHCenter
                    fontSize: Theme.s(22)
                    phrases: [
                        "No Java processes yet",
                        "Launch Minecraft to scan",
                        "Zero mod JARs required",
                        "Verified mapping preflight"
                    ]
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: "Start Minecraft, then click Refresh to detect the JVM."
                    color: Theme.subtext0
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.sp(12.5)
                }

                MaterialButton {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.topMargin: Theme.s(4)
                    text: "Scan again"
                    iconText: "↻"
                    variant: "tonal"
                    onClicked: ProcessScanner.refresh()
                }
            }
        }
    }
}
