pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io

// Asks which folder a new Claude session may work in. Nothing starts until the user approves it.
Rectangle {
    id: prompt

    property var recentFolders: []
    readonly property string home: Quickshell.env("HOME") || "/"
    // what is typed, as a full path without a trailing slash
    readonly property string folder: {
        let p = field.text.trim();
        if (p === "~" || p.startsWith("~/")) p = home + p.substring(1);
        return p.length > 1 ? p.replace(/\/+$/, "") : p;
    }
    property string error: ""

    signal approved(string folder)
    signal cancelled()

    function open(start) {
        error = "";
        show(start);
        visible = true;
        field.forceActiveFocus();
    }
    function show(path) { field.text = path === home ? "~" : (path.startsWith(home + "/") ? "~" + path.substring(home.length) : path); }
    function cancel() { visible = false; cancelled(); }
    function approve() {
        if (check.running) return;
        if (!folder.startsWith("/")) { error = "Type a full path, such as ~/projects"; return; }
        check.target = folder;
        check.command = ["test", "-d", folder];
        check.running = true;
    }

    visible: false
    color: "#F20C0C0C"

    Process {
        id: check
        property string target: ""
        onExited: function(code) {
            if (!prompt.visible) return;        // cancelled while checking
            if (code !== 0) { prompt.error = "That folder does not exist"; return; }
            prompt.visible = false;
            prompt.approved(target);
        }
    }

    // keeps clicks off the terminal underneath
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; hoverEnabled: true }

    component Choice: Rectangle {
        id: choice
        property string label: ""
        property bool primary: false
        signal picked()
        implicitWidth: choiceLabel.implicitWidth + 22
        implicitHeight: 28
        radius: 8
        color: primary ? (choiceMa.containsMouse ? "#FF5A60" : "#ED313A") : (choiceMa.containsMouse ? "#2AFFFFFF" : "#16FFFFFF")
        Accessible.role: Accessible.Button
        Accessible.name: label
        Text {
            id: choiceLabel
            anchors.centerIn: parent
            width: Math.min(implicitWidth, choice.width - 16)
            elide: Text.ElideMiddle
            text: choice.label
            font.family: "FiraCode Nerd Font"
            font.pixelSize: 11
            font.weight: choice.primary ? Font.Bold : Font.Medium
            color: choice.primary ? "#0C0C0C" : "#E6E6E6"
        }
        MouseArea { id: choiceMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: choice.picked() }
    }

    component Note: Text {
        font.family: "FiraCode Nerd Font"
        font.pixelSize: 10
        color: "#9E9E9E"
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 22
        spacing: 10

        Text {
            text: "New Claude session: which folder?"
            font.family: "FiraCode Nerd Font"
            font.pixelSize: 14
            font.weight: Font.Bold
            color: "#FAFAFA"
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 34
            radius: 9
            color: "#161616"
            border.width: 1
            border.color: field.activeFocus ? "#ED313A" : "#454545"
            TextInput {
                id: field
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 12
                verticalAlignment: TextInput.AlignVCenter
                clip: true
                selectByMouse: true
                font.family: "FiraCode Nerd Font"
                font.pixelSize: 12
                color: "#FAFAFA"
                onTextChanged: prompt.error = ""
                onAccepted: prompt.approve()
                Keys.onEscapePressed: prompt.cancel()
            }
        }

        Note { text: "Recent"; visible: prompt.recentFolders.length > 0 }
        Flow {
            Layout.fillWidth: true
            spacing: 6
            Repeater {
                model: prompt.recentFolders
                delegate: Choice {
                    required property string modelData
                    width: Math.min(implicitWidth, 260)
                    label: modelData.startsWith(prompt.home) ? "~" + modelData.substring(prompt.home.length) : modelData
                    onPicked: prompt.show(modelData)
                }
            }
        }

        Note { text: "Folders inside" }
        ListView {
            id: list
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 2
            boundsBehavior: Flickable.StopAtBounds
            header: Choice {
                visible: prompt.folder.length > 1
                height: visible ? 28 : 0
                label: "↑ up one folder"
                onPicked: prompt.show(prompt.folder.replace(/\/[^\/]*$/, "") || "/")
            }
            model: FolderListModel {
                folder: "file://" + (prompt.folder.startsWith("/") ? prompt.folder.split("/").map(encodeURIComponent).join("/") : prompt.home)
                showFiles: false
                showDotAndDotDot: false
            }
            delegate: Rectangle {
                id: row
                required property string fileName
                required property string filePath
                width: list.width
                height: 26
                radius: 7
                color: rowMa.containsMouse ? "#22ED313A" : "transparent"
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    x: 10
                    text: "󰉋  " + row.fileName
                    font.family: "FiraCode Nerd Font"
                    font.pixelSize: 11
                    color: "#DADADA"
                }
                MouseArea { id: rowMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: prompt.show(row.filePath) }
            }
        }

        Note {
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            color: prompt.error !== "" ? "#FF626A" : "#BDBDBD"
            text: prompt.error !== "" ? prompt.error : "Claude will be able to read and edit files in: " + prompt.folder
        }
        RowLayout {
            Layout.fillWidth: true
            Item { Layout.fillWidth: true }
            Choice { label: "Cancel"; onPicked: prompt.cancel() }
            Choice { label: "Approve and open"; primary: true; onPicked: prompt.approve() }
        }
    }
}
