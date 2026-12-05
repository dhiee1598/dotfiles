pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts

// Studio Minimal (VS Code Activity Bar Edition — Design 1/3):
// - Left Rail (25%): 44px VS Code Activity Bar (Files [3] | Commands | Sessions | Settings) + full-height pane
//     * Files: EDITED BY CLAUDE w/ paths + WORKSPACE FILES
//     * Commands: Filter + Starred top group (230ms hold-drag reorder) + Unstarred below (no duplicate pinned bar)
//     * Sessions: Recent conversations w/ Resume button (hides from Activity Bar if turned off in Settings)
//     * Settings: Selectable panel visibility toggles
// - Center (50%): ClawdMascot + v2.1.326 + ~ + VS Code Tabbed Terminal / File Diff Viewer
// - Right Rail (25%): Model & Effort slide-down accordion + Token & single-bar Context + spacious Task Checklist
Item {
    id: studio

    property real stageWidth: 1380
    property real stageHeight: 770
    property bool showCloseButton: false
    property bool cursorActive: true
    property bool agentRunning: false
    property string activeSection: "files" // "files" | "commands" | "sessions" | "settings"

    required property var store              // ClaudeStore (live) — StudioMockData has the same shape for previews
    property bool terminalAutoStart: false
    property string statusToast: ""
    property var openTabIds: []
    // the store of the session tab on screen (store is the first one, which also handles sign-in)
    readonly property var current: centerEditor.activeStore
    function stopAllSessions() { centerEditor.stopAllSessions() }
    // tabs follow the store, so a file Claude edits again shows its newest diff
    readonly property var openTabs: openTabIds.map(id => current.fileById(id)).filter(f => f !== null)
    property string activeTabId: "terminal"
    readonly property var terminal: centerEditor.terminal

    signal closeRequested()
    signal toggleRunningRequested()

    function openFileTab(fileObj) {
        if (!fileObj) return;
        if (openTabIds.indexOf(fileObj.id) < 0) openTabIds = openTabIds.concat([fileObj.id]);
        activeTabId = fileObj.id;
    }

    function closeFileTab(tabId) {
        const list = openTabIds.filter(id => id !== tabId);
        openTabIds = list;
        if (activeTabId === tabId) activeTabId = list.length > 0 ? list[list.length - 1] : "terminal";
    }

    // Everything the panel does goes through the terminal, typed as the user would type it.
    // Commands that need an argument are only typed; the rest run at once.
    readonly property var argCommands: ["/rename", "/export", "/memory", "/add-dir"]
    function typeIntoTerminal(text, run) {
        activeTabId = "terminal";
        if (!terminal) return;
        terminal.sendText(text + (run ? "\r" : ""));
        terminal.focusTerminal();
    }
    function runCommand(cmdName) {
        const builtin = current.builtinCommands.some(c => c.cmd === cmdName);
        typeIntoTerminal(builtin && argCommands.indexOf(cmdName) < 0 ? cmdName : cmdName + " ", builtin && argCommands.indexOf(cmdName) < 0);
    }
    // Claude Code resumes a session only in the folder it ran in: start the terminal again there with --resume
    function resumeSession(sessionObj) {
        if (!sessionObj || !terminal) return;
        const open = centerEditor.sessionNumberOf(sessionObj.id);
        if (open) { centerEditor.selectSession(open); return; }
        activeTabId = "terminal";
        current.launchArgs = ["--resume", sessionObj.id];
        if (sessionObj.cwd) current.cwd = sessionObj.cwd;
        terminal.restart();
        terminal.focusTerminal();
    }

    RowLayout {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 14

        // LEFT RAIL (25%): 44px VS Code Vertical Activity Bar + Dedicated Active Pane
        Rectangle {
            Layout.preferredWidth: Math.round(studio.stageWidth * 0.25)
            Layout.fillHeight: true
            radius: 16
            color: "#151515"
            border.color: "#24FFFFFF"
            border.width: 1
            clip: true

            RowLayout {
                anchors.fill: parent
                spacing: 0

                // Far-left 44px VS Code Activity Bar
                Rectangle {
                    Layout.preferredWidth: 44
                    Layout.fillHeight: true
                    color: "#101010"

                    Rectangle {
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        anchors.right: parent.right
                        width: 1
                        color: "#1DFFFFFF"
                    }

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.topMargin: 12
                        anchors.bottomMargin: 12
                        spacing: 6

                        Repeater {
                            model: [
                                { id: "files", glyph: "󰉋", show: studio.current.showEditedFiles || studio.current.showWorkspaceFiles },
                                { id: "commands", glyph: "❯_", show: true },
                                { id: "sessions", glyph: "↺", show: studio.current.showSessions },
                                { id: "settings", glyph: "⚙", show: true }
                            ]
                            delegate: Item {
                                id: actBtn
                                required property var modelData
                                readonly property bool active: studio.activeSection === modelData.id
                                visible: modelData.show
                                Layout.fillWidth: true
                                Layout.preferredHeight: 44

                                Rectangle {
                                    visible: actBtn.active
                                    anchors.left: parent.left
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 3
                                    height: 24
                                    radius: 1.5
                                    color: "#ED313A"
                                }

                                Rectangle {
                                    anchors.centerIn: parent
                                    width: 32
                                    height: 32
                                    radius: 9
                                    color: actBtn.active ? "#26ED313A" : (actMa.containsMouse ? "#15FFFFFF" : "transparent")
                                    Text {
                                        anchors.centerIn: parent
                                        text: actBtn.modelData.glyph
                                        font.family: "FiraCode Nerd Font"
                                        font.pixelSize: 15
                                        color: actBtn.active ? "#FF6068" : (actMa.containsMouse ? "#EFEFEF" : "#8D8D8D")
                                    }
                                }

                                // Orange badge showing count of files edited by Claude
                                Rectangle {
                                    visible: actBtn.modelData.id === "files" && studio.current.showEditedFiles
                                    anchors.right: parent.right
                                    anchors.bottom: parent.bottom
                                    anchors.rightMargin: 4
                                    anchors.bottomMargin: 4
                                    width: 14
                                    height: 14
                                    radius: 7
                                    color: "#ED313A"
                                    Text {
                                        anchors.centerIn: parent
                                        text: studio.current.editedFiles.length
                                        font.family: "FiraCode Nerd Font"
                                        font.pixelSize: 9
                                        font.weight: Font.Bold
                                        color: "#151515"
                                    }
                                }

                                MouseArea {
                                    id: actMa
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: studio.activeSection = actBtn.modelData.id
                                }
                            }
                        }

                        Item { Layout.fillHeight: true }
                    }
                }

                // Active Sidebar Body (full height next to Activity Bar)
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.margins: 12
                    spacing: 10

                    RowLayout {
                        Layout.fillWidth: true
                        Row {
                            spacing: 8
                            ClaudeLogo {
                                size: 16
                                color: "#ED313A"
                                glowOpacity: 0.35
                                anchors.verticalCenter: parent.verticalCenter
                            }
                            Text {
                                text: "Claude Code"
                                font.family: "FiraCode Nerd Font"
                                font.pixelSize: 14
                                font.weight: Font.Bold
                                color: "#F8F8F8"
                                anchors.verticalCenter: parent.verticalCenter
                            }
                        }
                        Item { Layout.fillWidth: true }
                        Text {
                            text: studio.activeSection.toUpperCase()
                            font.family: "FiraCode Nerd Font"
                            font.pixelSize: 9
                            font.letterSpacing: 0.6
                            color: "#8E8E8E"
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 1
                        color: "#1BFFFFFF"
                    }

                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true

                        StudioFilesPane {
                            anchors.fill: parent
                            visible: studio.activeSection === "files"
                            store: studio.current
                            activeFileId: studio.activeTabId
                            onFileActivated: function(f) { studio.openFileTab(f) }
                        }

                        StudioCommandsPane {
                            anchors.fill: parent
                            visible: studio.activeSection === "commands"
                            store: studio.current
                            onCommandTriggered: function(c) { studio.runCommand(c) }
                        }

                        StudioSessionsPane {
                            anchors.fill: parent
                            visible: studio.activeSection === "sessions"
                            store: studio.current
                            openSessionIds: centerEditor.openSessionIds
                            onSessionResumed: function(s) { studio.resumeSession(s) }
                        }

                        StudioFunctionsPane {
                            anchors.fill: parent
                            visible: studio.activeSection === "settings"
                            store: studio.current
                        }
                    }
                }
            }
        }

        // CENTER (50%): Clean Clawd + v2.1.326 + ~ + VS Code Tabbed Terminal / File Diff Viewer
        StudioCenterEditor {
            id: centerEditor
            Layout.fillWidth: true
            Layout.fillHeight: true
            agentRunning: studio.current.agentRunning
            cursorActive: studio.cursorActive
            statusToast: studio.statusToast
            cliVersion: studio.current.cliVersion
            currentDir: studio.current.shortPath(studio.current.cwd)
            mainStore: studio.store
            terminalAutoStart: studio.terminalAutoStart
            openTabs: studio.openTabs
            activeTabId: studio.activeTabId
            onSelectTab: function(id) { studio.activeTabId = id }
            onCloseTab: function(id) { studio.closeFileTab(id) }
        }

        // RIGHT RAIL (25%): Model/Effort slide-down + Token & single-bar Context + spacious Task Checklist
        StudioRightRail {
            Layout.preferredWidth: Math.round(studio.stageWidth * 0.25)
            Layout.fillHeight: true
            agentRunning: studio.current.agentRunning
            modelOptions: studio.current.modelOptions
            effortOptions: studio.current.effortOptions
            modelIndex: studio.current.modelIndex
            effortIndex: studio.current.effortIndex
            modelLabel: studio.current.modelName
            effortLabel: studio.current.effortLevel
            sessionLimitKnown: studio.current.limitSession !== null
            weekLimitKnown: studio.current.limitWeek !== null
            sessionUsedPct: studio.current.limitSession ? studio.current.limitSession.pct : 0
            sessionResetText: studio.current.limitSession ? studio.current.limitSession.resetText : ""
            weekUsedPct: studio.current.limitWeek ? studio.current.limitWeek.pct : 0
            weekResetText: studio.current.limitWeek ? studio.current.limitWeek.resetText : ""
            contextUsedPct: studio.current.contextUsedPct
            contextBufferPct: 0
            contextSummaryText: studio.current.contextSummaryText
            contextFreeText: studio.current.contextFreeText
            checklist: studio.current.checklist
            onModelPicked: function(idx) { studio.typeIntoTerminal("/model " + studio.current.modelOptions[idx].slug, true) }
            onEffortPicked: function(idx) { studio.typeIntoTerminal("/effort " + studio.current.effortOptions[idx].slug, true) }
        }
    }
}
