import QtQuick
import Quickshell

// The Claude Panel on screen: an ordinary window that Hyprland floats, so SUPER + drag moves and resizes it.
FloatingWindow {
    id: win
    // where the launch streak starts (towards the Waybar robot)
    property real startX: width - 40
    property real startY: 20
    property real startHoleR: 25
    readonly property alias experience: experience
    signal finished()
    // set when the shell made it (ClaudePanel singleton), so it can be folded and unfolded
    property var controller: null
    Component.onCompleted: {
        if (controller) controller.overlay = win;
        Quickshell.execDetached(["mkdir", "-p", experience.store.runDir]);
    }

    title: "claude-panel"
    implicitWidth: 1380
    implicitHeight: 770
    minimumSize: Qt.size(1100, 640)
    color: "transparent"

    // closed by the compositor (SUPER + Q): end the session instead of living on with no window
    onVisibleChanged: if (!visible) { experience.store.stopSession(); win.finished() }

    PanelSfx { id: sfx }

    ClaudeExperience {
        id: experience
        anchors.fill: parent
        startX: win.startX
        startY: win.startY
        startHoleR: win.startHoleR
        shaderUrl: sfx.shaderUrl
        showCloseButton: true
        onSfxRequested: function(file, vol) { sfx.play(file, vol) }
        onFinished: win.finished()
    }
}
