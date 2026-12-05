import QtQuick

// Holds the panel's terminal. ClaudeTerminalView.qml imports qmltermwidget; when that module is missing the Loader
// fails alone and this shows how to install it, so the rest of the panel still works.
Item {
    id: root

    property string program: "bash"
    property var args: []
    property string workDir: ""
    property string colorScheme: ""
    property bool autoStart: false
    readonly property bool available: loader.status === Loader.Ready && loader.item !== null
    readonly property bool started: available && loader.item.started
    readonly property int shellPid: available ? loader.item.shellPid : 0
    property bool ended: false            // the session ran and exited (/exit, a crash): offer a new one

    signal finished()

    function start() { if (available) { ended = false; loader.item.start(); } }
    // a fresh terminal (the old one's program has exited) running a new session, ready to type in
    function restart() {
        ended = false;
        loader.active = false;
        Qt.callLater(() => { loader.active = true; Qt.callLater(() => { root.start(); root.focusTerminal(); }); });
    }
    function sendText(text) { if (available) loader.item.sendText(text); }
    function focusTerminal() { if (available) loader.item.focusTerminal(); }
    function historyText() { return available ? loader.item.historyText() : ""; }
    function pressKey(key, modifiers) { if (available) loader.item.pressKey(key, modifiers); }

    onAutoStartChanged: if (autoStart && available) start()

    Loader {
        id: loader
        anchors.fill: parent
        source: "ClaudeTerminalView.qml"
        onLoaded: {
            item.program = Qt.binding(() => root.program);
            item.args = Qt.binding(() => root.args);
            item.workDir = Qt.binding(() => root.workDir);
            item.colorScheme = Qt.binding(() => root.colorScheme);
            item.finished.connect(() => { root.ended = true; root.finished(); });
            if (root.autoStart) Qt.callLater(root.start);
        }
    }

    // the session ended: a quiet card over the old screen with a way to start again
    Rectangle {
        visible: root.ended
        anchors.centerIn: parent
        width: endCol.implicitWidth + 40
        height: endCol.implicitHeight + 28
        radius: 14
        color: "#EE161616"
        border.width: 1
        border.color: "#4CED313A"
        Column {
            id: endCol
            anchors.centerIn: parent
            spacing: 10
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "The Claude session ended"
                font.family: "FiraCode Nerd Font"
                font.pixelSize: 14
                font.weight: Font.DemiBold
                color: "#FAFAFA"
            }
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                width: newLbl.implicitWidth + 28
                height: 32
                radius: 9
                color: newMa.containsMouse ? "#3AED313A" : "#22ED313A"
                border.width: 1
                border.color: "#80ED313A"
                Text {
                    id: newLbl
                    anchors.centerIn: parent
                    text: "Start a new session"
                    font.family: "FiraCode Nerd Font"
                    font.pixelSize: 12
                    font.weight: Font.Medium
                    color: "#FFFFFF"
                }
                MouseArea {
                    id: newMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.restart()
                }
            }
        }
    }

    Column {
        visible: loader.status === Loader.Error
        anchors.centerIn: parent
        width: Math.min(parent.width - 40, 420)
        spacing: 10
        Text {
            width: parent.width
            text: "The terminal needs qmltermwidget"
            font.family: "FiraCode Nerd Font"
            font.pixelSize: 15
            font.weight: Font.DemiBold
            color: "#FAFAFA"
            horizontalAlignment: Text.AlignHCenter
        }
        Text {
            width: parent.width
            text: "Install it, then reopen Claude:"
            font.family: "FiraCode Nerd Font"
            font.pixelSize: 12
            color: "#A9A9A9"
            horizontalAlignment: Text.AlignHCenter
        }
        Rectangle {
            width: parent.width
            height: 34
            radius: 9
            color: "#161616"
            border.width: 1
            border.color: "#4CED313A"
            Text {
                anchors.centerIn: parent
                text: "sudo pacman -S qmltermwidget"
                font.family: "FiraCode Nerd Font"
                font.pixelSize: 12
                color: "#FE6C73"
            }
        }
    }
}
