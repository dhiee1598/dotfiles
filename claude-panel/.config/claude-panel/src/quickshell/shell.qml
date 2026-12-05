//@ pragma UseQApplication
import QtQuick
import Quickshell
import Quickshell.Io
import "features/claude"

// Runs only the Claude panel. The process lives while the panel does: closing the panel quits it.
ShellRoot {
    // editing these files must not reload the panel: a reload kills the running session
    Component.onCompleted: Quickshell.watchFiles = false

    ClaudeWelcomeOverlay {
        id: overlay
        onFinished: Qt.quit()
    }

    IpcHandler {
        target: "claude"
        // fade out, end the Claude session and quit
        function close(): void { overlay.experience.close(); }
        // answers while the window is not mapped yet, so claude-panel.sh does not start a second panel;
        // showing and hiding an open window is done there
        function toggle(): void {}
    }
}
