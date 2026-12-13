import QtQuick
import McOverlay 1.0

// Section 4.6 ChatGPT-style solid-circle push typewriter kinetic hero visual.
// 4-phase state machine: intro -> reveal -> hold (breathing) -> retract + color shift.
Item {
    id: root

    property var phrases: [
        "Ready to attach",
        "Zero mod JARs",
        "Verified mappings",
        "Native OpenGL HUD",
        "Quiet & responsive"
    ]
    property real fontSize: Theme.s(26)
    property bool active: visible && !Theme.smokeTestMode

    implicitWidth: Math.max(Theme.s(280), heroRow.implicitWidth + Theme.s(24))
    implicitHeight: Math.round(fontSize * 1.65)

    property int phraseIndex: 0
    property int visibleChars: 0
    property string phase: "intro" // intro | reveal | hold | retract
    property real dotScale: 1.0
    property int paletteIndex: 0

    readonly property var lightPairs: [
        { "dot": "#8839ef", "text": "#4c4f69" },
        { "dot": "#1e66f5", "text": "#4c4f69" },
        { "dot": "#179299", "text": "#4c4f69" },
        { "dot": "#fe640b", "text": "#575279" },
        { "dot": "#dd7878", "text": "#575279" }
    ]
    readonly property var darkPairs: [
        { "dot": "#cba6f7", "text": "#cdd6f4" },
        { "dot": "#89b4fa", "text": "#cdd6f4" },
        { "dot": "#94e2d5", "text": "#c6d0f5" },
        { "dot": "#fab387", "text": "#cdd6f4" },
        { "dot": "#f2cdcd", "text": "#cdd6f4" }
    ]
    readonly property color activeDotColor: Theme.dark
                                            ? darkPairs[paletteIndex % darkPairs.length].dot
                                            : lightPairs[paletteIndex % lightPairs.length].dot
    readonly property color activeTextColor: Theme.dark
                                             ? darkPairs[paletteIndex % darkPairs.length].text
                                             : lightPairs[paletteIndex % lightPairs.length].text
    readonly property string currentPhrase: phrases.length > 0
                                            ? phrases[phraseIndex % phrases.length]
                                            : "Arcveil"

    property color displayDotColor: activeDotColor
    property color displayTextColor: activeTextColor
    Behavior on displayDotColor { ColorAnimation { duration: 520; easing.type: Easing.OutCubic } }
    Behavior on displayTextColor { ColorAnimation { duration: 520; easing.type: Easing.OutCubic } }

    Component.onCompleted: {
        if (!active) {
            visibleChars = currentPhrase.length
            phase = "hold"
            dotScale = 1.0
        } else {
            startIntro()
        }
    }

    onActiveChanged: {
        if (!active) {
            phaseTimer.stop()
            charTimer.stop()
            breathAnim.stop()
            visibleChars = currentPhrase.length
            dotScale = 1.0
        } else {
            startIntro()
        }
    }

    function startIntro() {
        phase = "intro"
        visibleChars = 0
        introAnim.restart()
        phaseTimer.interval = 420
        phaseTimer.restart()
    }

    NumberAnimation {
        id: introAnim
        target: root
        property: "dotScale"
        from: 0.78
        to: 1.0
        duration: 420
        easing.type: Easing.BezierSpline
        easing.bezierCurve: [0.34, 1.56, 0.64, 1.0, 1.0, 1.0]
    }

    SequentialAnimation {
        id: breathAnim
        running: root.active && root.phase === "hold"
        loops: Animation.Infinite
        NumberAnimation { target: root; property: "dotScale"; to: 1.07; duration: 920; easing.type: Easing.InOutSine }
        NumberAnimation { target: root; property: "dotScale"; to: 1.00; duration: 920; easing.type: Easing.InOutSine }
    }

    Timer {
        id: phaseTimer
        repeat: false
        onTriggered: {
            if (!root.active) return
            if (root.phase === "intro") {
                root.phase = "reveal"
                charTimer.interval = 72
                charTimer.restart()
            } else if (root.phase === "hold") {
                breathAnim.stop()
                root.dotScale = 1.0
                root.phase = "retract"
                const len = Math.max(1, root.currentPhrase.length)
                charTimer.interval = Math.max(18, Math.round(420 / len))
                charTimer.restart()
            }
        }
    }

    Timer {
        id: charTimer
        repeat: true
        onTriggered: {
            if (!root.active) {
                stop()
                return
            }
            if (root.phase === "reveal") {
                if (root.visibleChars < root.currentPhrase.length) {
                    root.visibleChars += 1
                } else {
                    stop()
                    root.phase = "hold"
                    phaseTimer.interval = 1880
                    phaseTimer.restart()
                }
            } else if (root.phase === "retract") {
                if (root.visibleChars > 0) {
                    root.visibleChars -= 1
                    if (root.visibleChars === Math.floor(root.currentPhrase.length * 0.45)) {
                        root.paletteIndex = (root.paletteIndex + 1) % 5
                    }
                } else {
                    stop()
                    root.phraseIndex = (root.phraseIndex + 1) % root.phrases.length
                    root.phase = "reveal"
                    charTimer.interval = 72
                    charTimer.restart()
                }
            }
        }
    }

    Row {
        id: heroRow
        anchors.centerIn: parent
        spacing: root.visibleChars > 0 ? Theme.s(10) : 0

        Behavior on spacing {
            NumberAnimation {
                duration: 180
                easing.type: Easing.BezierSpline
                easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
            }
        }

        Row {
            id: charRow
            anchors.verticalCenter: parent.verticalCenter
            spacing: 0

            Repeater {
                model: root.currentPhrase.length
                delegate: Text {
                    required property int index
                    readonly property bool shown: index < root.visibleChars
                    text: root.currentPhrase.charAt(index)
                    color: root.displayTextColor
                    font.family: Theme.fontFamily
                    font.pixelSize: Math.round(root.fontSize)
                    font.weight: Font.DemiBold
                    opacity: shown ? 1.0 : 0.0
                    scale: shown ? 1.0 : 0.78
                    visible: shown || opacity > 0.01
                    width: shown ? implicitWidth : 0
                    transformOrigin: Item.Center

                    Behavior on opacity {
                        NumberAnimation { duration: 170; easing.type: Easing.OutCubic }
                    }
                    Behavior on scale {
                        NumberAnimation {
                            duration: 180
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
                        }
                    }
                    Behavior on width {
                        NumberAnimation {
                            duration: 150
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
                        }
                    }
                }
            }
        }

        Rectangle {
            id: solidDot
            anchors.verticalCenter: parent.verticalCenter
            width: Math.round(root.fontSize * 0.80)
            height: width
            radius: width / 2
            antialiasing: true
            color: root.displayDotColor
            scale: root.dotScale
            transformOrigin: Item.Center
        }
    }
}
