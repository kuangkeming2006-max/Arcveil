import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Window
import McOverlay 1.0

ApplicationWindow {
    id: app

    width: AppSettings.windowWidth
    height: AppSettings.windowHeight
    minimumWidth: 1040
    minimumHeight: 680
    property bool startupReady: false
    visible: startupReady
    title: "Arcveil"
    color: Theme.crust
    // Keep the real Windows caption, snap targets and DPI-aware resize frame.
    flags: Qt.Window
    readonly property int chromeHeight: 0

    // Canonical Catppuccin x M3 tokens mapped cleanly to legacy host property names
    readonly property bool darkTheme: Theme.dark
    readonly property color backgroundColor: Theme.crust
    readonly property color surfaceColor: Theme.base
    readonly property color surfaceElevatedColor: Theme.mantle
    readonly property color surfaceVariant: Theme.surface0
    readonly property color primaryColor: Theme.accent
    readonly property color primaryContainer: Theme.accentContainer
    readonly property color primaryContainerText: Theme.onAccentContainer
    readonly property color textColor: Theme.text
    readonly property color secondaryTextColor: Theme.subtext0
    readonly property color outlineColor: Theme.overlay0
    readonly property color outlineVariantColor: Theme.divider
    readonly property color hoverColor: Theme.hoverOverlay
    readonly property color selectedIconColor: Theme.accentContainer
    readonly property color primaryForegroundColor: Theme.onAccent
    readonly property color primaryContainerMutedText: Theme.accentMutedText

    property bool windowPersistenceReady: false
    property bool exitConfirmed: false
    readonly property var menuHotkeyOptions: [
        { "label": "Apostrophe (')", "value": 222 },
        { "label": "Insert", "value": 45 },
        { "label": "Home", "value": 36 },
        { "label": "End", "value": 35 },
        { "label": "F8", "value": 119 },
        { "label": "F9", "value": 120 },
        { "label": "F10", "value": 121 },
        { "label": "F12", "value": 123 }
    ]
    readonly property real defaultNavigationPaneWidth: 236
    readonly property real minimumNavigationPaneWidth: 208
    readonly property real maximumNavigationPaneWidth: 320
    property real requestedNavigationPaneWidth: AppSettings.navigationPaneWidth
    readonly property real navigationPaneWidth: Math.round(
                                                    Math.max(minimumNavigationPaneWidth,
                                                             Math.min(requestedNavigationPaneWidth,
                                                                      Math.min(maximumNavigationPaneWidth,
                                                                               width - 720))))
    readonly property bool hasSelectedProcess: ProcessScanner.selectedPid !== 0
                                               || OverlayManager.targetPid !== 0
    readonly property bool sessionAvailable: OverlayManager.attached
                                             || OverlayManager.state === OverlayManager.Error
    property bool browsingProcesses: false
    readonly property bool workspaceUnlocked: sessionAvailable && !browsingProcesses
    readonly property int activeTargetPid: OverlayManager.targetPid !== 0
                                           ? OverlayManager.targetPid
                                           : ProcessScanner.selectedPid
    readonly property string activeTargetTitle: OverlayManager.targetPid !== 0
                                                ? OverlayManager.targetTitle
                                                : (ProcessScanner.processForPid(activeTargetPid).windowTitle
                                                   || (activeTargetPid === 0 ? "" : "PID " + activeTargetPid))
    readonly property var setupNavigationItems: [
        { "icon": "⌕", "label": "Scanner", "description": "Discover Java processes", "route": "scanner" },
        { "icon": "i", "label": "About", "description": "Arcveil · " + MappingService.internalVersion, "route": "about" },
        { "icon": "⚙", "label": "Settings", "description": "Theme & discovery", "route": "settings" }
    ]
    readonly property var featureNavigationItems: [
        { "icon": "⌂", "label": "Main", "description": "Session & controls", "route": "main" },
        { "icon": "P", "label": "Player Status", "description": "Identity, health & skin", "route": "player" },
        { "icon": "◆", "label": "Config", "description": "Profiles & presets", "route": "config" },
        { "icon": "H", "label": "Hypixel", "description": "Official API stats", "route": "hypixel" },
        { "icon": "⚙", "label": "Settings", "description": "Theme & runtime", "route": "settings" }
    ]
    readonly property var navigationItems: workspaceUnlocked
                                           ? featureNavigationItems
                                           : setupNavigationItems

    property string activeRoute: "scanner"
    property int lastRouteIndex: 0
    property real routeSlideDirection: 1.0
    onActiveRouteChanged: {
        Lifecycle.record("navigation: " + activeRoute)
        const nextIdx = pageIndexForRoute(activeRoute)
        routeSlideDirection = nextIdx >= lastRouteIndex ? 1.0 : -1.0
        lastRouteIndex = nextIdx
        Qt.callLater(function() { pageEnterAnimation.restart() })
    }

    // Section 5.2 & 6.2: Global theme crossfade via high-DPI snapshot overlay (220ms OutCubic)
    function applyThemeTransition(mutateFn) {
        if (Theme.smokeTestMode || !visible) {
            mutateFn()
            return
        }
        shellRoot.grabToImage(function(result) {
            if (result && result.url.toString().length > 0) {
                themeFadeOverlay.source = result.url
                themeFadeOverlay.opacity = 1.0
                themeFadeOverlay.visible = true
                mutateFn()
                themeFadeAnim.restart()
            } else {
                mutateFn()
            }
        })
    }

    property alias autoRefresh: autoRefreshBinding.value
    QtObject {
        id: autoRefreshBinding
        property bool value: AppSettings.processAutoRefresh
        onValueChanged: if (AppSettings.processAutoRefresh !== value)
                            AppSettings.processAutoRefresh = value
    }
    property var pendingProcess: ({})
    property bool scanFeedbackVisible: false

    function menuHotkeyIndex(virtualKey) {
        for (let index = 0; index < menuHotkeyOptions.length; ++index) {
            if (menuHotkeyOptions[index].value === virtualKey)
                return index
        }
        return 0
    }

    function menuHotkeyLabel(virtualKey) {
        for (let index = 0; index < menuHotkeyOptions.length; ++index) {
            if (menuHotkeyOptions[index].value === virtualKey)
                return menuHotkeyOptions[index].label
        }
        if ((virtualKey >= 48 && virtualKey <= 57)
                || (virtualKey >= 65 && virtualKey <= 90))
            return String.fromCharCode(virtualKey)
        return "Key " + virtualKey
    }

    onRequestedNavigationPaneWidthChanged: navigationWidthSave.restart()
    onWidthChanged: if (windowPersistenceReady) windowSizeSave.restart()
    onHeightChanged: if (windowPersistenceReady) windowSizeSave.restart()
    onVisibleChanged: if (visible) Theme.syncWindowChrome(app)
    onClosing: function(close) {
        Lifecycle.record("main window close requested")
        if ((OverlayManager.attached || OverlayManager.busy) && !exitConfirmed) {
            close.accepted = false
            confirmExitDialog.open()
            return
        }
        AppSettings.windowWidth = width
        AppSettings.windowHeight = height
        Lifecycle.requestExit("main window accepted close")
    }

    Popup {
        id: confirmExitDialog
        parent: Overlay.overlay
        anchors.centerIn: parent
        width: Math.min(Theme.s(420), app.width - Theme.s(64))
        implicitHeight: exitCol.implicitHeight + Theme.s(44)
        modal: true
        focus: true
        padding: 0
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

        Overlay.modal: Rectangle {
            color: Theme.scrim
            Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
        }
        background: Rectangle {
            radius: Theme.s(14)
            color: Theme.base
            border.width: 1
            border.color: Theme.divider
        }
        contentItem: ColumnLayout {
            id: exitCol
            anchors.fill: parent
            anchors.margins: Theme.s(20)
            spacing: Theme.s(12)
            Text {
                text: "Close Arcveil?"
                color: Theme.text
                font.family: Theme.fontFamily
                font.pixelSize: Theme.sp(16)
                font.weight: Font.DemiBold
            }
            Text {
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                text: "Closing will disconnect the current game overlay. Choose Cancel to keep the session running."
                color: Theme.subtext0
                font.family: Theme.fontFamily
                font.pixelSize: Theme.sp(13)
            }
            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: Theme.s(4)
                spacing: Theme.s(8)
                Item { Layout.fillWidth: true }
                MaterialButton {
                    text: "Cancel"
                    variant: "ghost"
                    onClicked: confirmExitDialog.close()
                }
                MaterialButton {
                    text: "Disconnect & close"
                    variant: "tonal_danger"
                    onClicked: {
                        app.exitConfirmed = true
                        confirmExitDialog.close()
                        app.close()
                    }
                }
            }
        }
    }

    Component.onCompleted: {
        windowPersistenceReady = true
        Theme.syncWindowChrome(app)
    }

    Timer {
        id: navigationWidthSave
        interval: 180
        repeat: false
        onTriggered: AppSettings.navigationPaneWidth = app.requestedNavigationPaneWidth
    }

    Timer {
        id: windowSizeSave
        interval: 260
        repeat: false
        onTriggered: {
            AppSettings.windowWidth = app.width
            AppSettings.windowHeight = app.height
        }
    }

    readonly property bool injectionInProgress:
        OverlayManager.state === OverlayManager.Validating
        || OverlayManager.state === OverlayManager.StartingIpc
        || OverlayManager.state === OverlayManager.LaunchingAttachHelper
        || OverlayManager.state === OverlayManager.WaitingForAgent
        || OverlayManager.state === OverlayManager.WaitingForOpenGL
    readonly property bool waitingForOpenGL:
        OverlayManager.state === OverlayManager.WaitingForOpenGL
    readonly property real injectionPhaseProgress:
        OverlayManager.state === OverlayManager.Validating ? 0.14
        : (OverlayManager.state === OverlayManager.StartingIpc ? 0.30
           : (OverlayManager.state === OverlayManager.LaunchingAttachHelper ? 0.48
              : (OverlayManager.state === OverlayManager.WaitingForAgent ? 0.66
                 : (OverlayManager.state === OverlayManager.WaitingForOpenGL ? 0.84
                    : (OverlayManager.state === OverlayManager.Active ? 1.0 : 0.0)))))
    readonly property int injectionPhaseNumber:
        OverlayManager.state === OverlayManager.Validating ? 1
        : (OverlayManager.state === OverlayManager.StartingIpc ? 2
           : (OverlayManager.state === OverlayManager.LaunchingAttachHelper ? 3
              : (OverlayManager.state === OverlayManager.WaitingForAgent ? 4
                 : (OverlayManager.state === OverlayManager.WaitingForOpenGL ? 5
                    : (OverlayManager.state === OverlayManager.Active ? 6 : 0)))))
    readonly property string injectionPhaseLabel:
        OverlayManager.state === OverlayManager.Validating ? "Validating process"
        : (OverlayManager.state === OverlayManager.StartingIpc ? "Opening secure channel"
           : (OverlayManager.state === OverlayManager.LaunchingAttachHelper ? "Loading native agent"
              : (OverlayManager.state === OverlayManager.WaitingForAgent ? "Starting in-game runtime"
                 : (OverlayManager.state === OverlayManager.WaitingForOpenGL ? "Waiting for a game frame"
                    : (OverlayManager.state === OverlayManager.Active ? "Overlay ready" : "")))))

    function openAttachDialog(pid) {
        if (pid === OverlayManager.targetPid && app.sessionAvailable) {
            app.browsingProcesses = false
            app.activeRoute = "main"
            return
        }
        ProcessScanner.selectProcess(pid)
        const details = ProcessScanner.processForPid(pid)
        pendingProcess = {
            "pid": pid,
            "windowTitle": details.windowTitle
                           || (OverlayManager.targetPid === pid
                               ? OverlayManager.targetTitle : "Selected Java process"),
            "hasWindow": details.hasWindow === true || OverlayManager.attached
        }
        attachDialog.open()
    }

    function pageIndexForRoute(route) {
        if (route === "config") return 1
        if (route === "main") return 2
        if (route === "hypixel") return 3
        if (route === "player") return 4
        if (route === "about") return 5
        if (route === "settings") return 6
        return 0
    }

    function browseProcesses() {
        browsingProcesses = true
        activeRoute = "scanner"
        ProcessScanner.refreshOnce()
    }

    function returnToSession() {
        browsingProcesses = false
        activeRoute = "main"
    }

    function clearScannerSelection() {
        pendingProcess = ({})
        ProcessScanner.selectProcess(0)
        ProcessScanner.refreshOnce()
    }

    Connections {
        target: ProcessScanner

        function onSelectedPidChanged() {
            if (!app.hasSelectedProcess && !app.sessionAvailable && !OverlayManager.busy)
                app.activeRoute = "scanner"
        }

        function onRefreshingChanged() {
            if (ProcessScanner.refreshing) {
                scanFeedbackDismiss.stop()
                app.scanFeedbackVisible = true
            } else if (app.scanFeedbackVisible) {
                scanFeedbackDismiss.restart()
            }
        }
    }

    Connections {
        target: OverlayManager

        function onTargetExited() {
            app.browsingProcesses = true
            app.activeRoute = "scanner"
            ProcessScanner.refreshOnce()
        }

        function onStateChanged() {
            if (OverlayManager.state === OverlayManager.WaitingForOpenGL) {
                app.browsingProcesses = false
                app.activeRoute = "main"
            } else if (OverlayManager.state === OverlayManager.Active) {
                app.browsingProcesses = false
                app.activeRoute = "main"
                injectionSnackbar.open()
                injectionSnackbar.closeTimer.restart()
            } else if (OverlayManager.state === OverlayManager.Error) {
                app.browsingProcesses = false
                app.activeRoute = "main"
                injectionSnackbar.closeTimer.stop()
                injectionSnackbar.close()
            } else if (OverlayManager.state === OverlayManager.Detached) {
                app.browsingProcesses = false
                app.activeRoute = "scanner"
                injectionSnackbar.closeTimer.stop()
                injectionSnackbar.close()
            }
        }
    }

    Timer {
        interval: 5000
        repeat: true
        running: app.autoRefresh && !ProcessScanner.refreshing
        onTriggered: ProcessScanner.refresh()
    }

    Timer {
        id: scanFeedbackDismiss
        interval: 1250
        repeat: false
        onTriggered: app.scanFeedbackVisible = false
    }

    // Outer shell canvas in Catppuccin crust (Tier 1)
    Item {
        id: shellRoot
        anchors.fill: parent

        Rectangle {
            anchors.fill: parent
            color: Theme.crust
        }

        WindowChrome { id: windowChrome; host: app }

        NavigationRail {
            id: navigationRail
            host: app
            anchors.top: windowChrome.bottom
            onRouteRequested: function(route) { app.activeRoute = route }
            onBrowseRequested: app.browseProcesses()
            onReturnRequested: app.returnToSession()
            onClearSelectionRequested: app.clearScannerSelection()
            onCancelAttachRequested: OverlayManager.cancelAttach()
            onPaneWidthRequested: function(paneWidth) { app.requestedNavigationPaneWidth = paneWidth }
            onPaneWidthCommitted: AppSettings.navigationPaneWidth = app.requestedNavigationPaneWidth
        }

        // Main embedded workspace card (Section 3.3A: 8px breathing inset on crust, 14px radius, 1px divider)
        Rectangle {
            id: workspaceCard
            anchors.left: navigationRail.right
            anchors.right: parent.right
            anchors.top: windowChrome.bottom
            anchors.bottom: parent.bottom
            anchors.topMargin: 8
            anchors.rightMargin: 8
            anchors.bottomMargin: 8
            radius: Theme.s(14)
            antialiasing: true
            color: Theme.base
            border.width: 1
            border.color: Theme.divider
            clip: true

            // Optional micro-texture (solid | dots | ambient) cleanly inside rounded base canvas
            CanvasBackdrop {
                anchors.fill: parent
                anchors.margins: 1
            }

            Item {
                id: workspace
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.bottom: actionBar.top
                clip: true

                property real slideOffset: 0
                transform: Translate { y: workspace.slideOffset }

                // Section 5.2: Bidirectional 200ms OutCubic 8px page transition
                SequentialAnimation {
                    id: pageEnterAnimation
                    PropertyAction { target: workspace; property: "opacity"; value: 0.72 }
                    PropertyAction {
                        target: workspace
                        property: "slideOffset"
                        value: 8 * app.routeSlideDirection
                    }
                    ParallelAnimation {
                        NumberAnimation {
                            target: workspace
                            property: "opacity"
                            to: 1.0
                            duration: 200
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
                        }
                        NumberAnimation {
                            target: workspace
                            property: "slideOffset"
                            to: 0
                            duration: 200
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
                        }
                    }
                }

                StackLayout {
                    anchors.fill: parent
                    currentIndex: app.pageIndexForRoute(app.activeRoute)

                    ProcessScannerPage {
                        host: app
                        workspaceWidth: workspace.width
                        onAttachRequested: function(pid) { app.openAttachDialog(pid) }
                    }

                    ConfigWorkspacePage { host: app }

                    SessionDashboardPage {
                        host: app
                        onBrowseRequested: app.browseProcesses()
                        onAttachRequested: function(pid) { OverlayManager.attachToProcess(pid) }
                        onDetachRequested: OverlayManager.detach()
                        onCancelAttachRequested: OverlayManager.cancelAttach()
                    }

                    HypixelPage { host: app }

                    PlayerStatusPage {
                        surfaceColor: app.surfaceElevatedColor
                        textColor: app.textColor
                        secondaryTextColor: app.secondaryTextColor
                        primaryColor: app.primaryColor
                    }

                    AboutPage { host: app }

                    SettingsPage {
                        host: app
                        onMappingConsoleRequested: mappingConsole.open()
                        onAutoRefreshRequested: function(enabled) { app.autoRefresh = enabled }
                    }
                }
            }

            SessionActionBar {
                id: actionBar
                host: app
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                onAttachRequested: function(pid) { app.openAttachDialog(pid) }
            }
        }
    }

    // High-DPI snapshot crossfade layer for 220ms OutCubic global theme transitions
    Image {
        id: themeFadeOverlay
        anchors.fill: parent
        z: 9999
        visible: false
        smooth: true
        cache: false
        NumberAnimation {
            id: themeFadeAnim
            target: themeFadeOverlay
            property: "opacity"
            from: 1.0
            to: 0.0
            duration: 220
            easing.type: Easing.BezierSpline
            easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
            onFinished: {
                themeFadeOverlay.visible = false
                themeFadeOverlay.source = ""
            }
        }
    }

    InjectionSnackbar { id: injectionSnackbar; host: app }

    MappingProgressWindow { id: mappingProgressWindow; host: app }
    Shortcut { sequence: "Ctrl+Shift+P"; onActivated: MappingProgress.open() }
    MappingConsole { id: mappingConsole; host: app }
    Shortcut { sequence: "Ctrl+Shift+M"; onActivated: mappingConsole.open() }

    AttachDialog {
        id: attachDialog
        host: app
        onConfirmAttach: function(pid) {
            OverlayManager.interactive = false
            if (OverlayManager.attachToProcess(pid)) {
                attachDialog.close()
                app.browsingProcesses = false
                app.activeRoute = "main"
            }
        }
    }
}
