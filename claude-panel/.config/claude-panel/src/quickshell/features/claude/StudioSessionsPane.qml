pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts

// Recent Claude rooms list with one-click Resume and a two-click Delete (to the trash).
Flickable {
    id: pane

    required property var store
    property var openSessionIds: []        // conversations running in a tab
    signal sessionResumed(var sessionObj)

    contentHeight: col.implicitHeight
    clip: true
    boundsBehavior: Flickable.StopAtBounds

    ColumnLayout {
        id: col
        width: pane.width
        spacing: 6

        Text {
            text: "RECENT SESSIONS, ALL FOLDERS"
            font.family: "FiraCode Nerd Font"
            font.pixelSize: 10
            font.weight: Font.Medium
            font.letterSpacing: 0.6
            color: "#9E9E9E"
        }

        Text {
            Layout.fillWidth: true
            visible: pane.store.sessionError !== undefined && pane.store.sessionError !== ""
            text: "Not deleted: " + pane.store.sessionError
            wrapMode: Text.Wrap
            font.family: "FiraCode Nerd Font"
            font.pixelSize: 10
            color: "#FF626A"
        }

        Repeater {
            model: pane.store.recentSessions
            delegate: Rectangle {
                id: sRow
                required property var modelData
                readonly property bool current: pane.openSessionIds.indexOf(modelData.id) >= 0
                Layout.fillWidth: true
                Layout.preferredHeight: 56
                radius: 10
                color: current
                    ? "#20ED313A"
                    : (sMa.containsMouse ? "#16FFFFFF" : "#0DFFFFFF")
                border.width: 1
                border.color: current ? "#68ED313A" : (sMa.containsMouse ? "#28FFFFFF" : "transparent")

                MouseArea {
                    id: sMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: pane.sessionResumed(sRow.modelData)
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 8
                    spacing: 8

                    Column {
                        Layout.fillWidth: true
                        spacing: 3
                        Text {
                            width: parent.width
                            text: sRow.modelData.title
                            font.family: "FiraCode Nerd Font"
                            font.pixelSize: 12
                            font.weight: Font.Medium
                            color: sRow.current ? "#FFFFFF" : "#EAEAEA"
                            elide: Text.ElideRight
                        }
                        Text {
                            width: parent.width
                            // every folder's sessions are listed (like /resume's "all"): say where each one ran
                            text: [sRow.modelData.time, sRow.modelData.dir, sRow.modelData.model].filter(t => t).join(", ")
                            font.family: "FiraCode Nerd Font"
                            font.pixelSize: 10
                            color: "#8E8E8E"
                            elide: Text.ElideRight
                        }
                    }

                    Rectangle {
                        Layout.preferredWidth: resLbl.implicitWidth + 14
                        Layout.preferredHeight: 24
                        radius: 8
                        color: sRow.current ? "#34ED313A" : (sMa.containsMouse ? "#ED313A" : "#1CFFFFFF")
                        Text {
                            id: resLbl
                            anchors.centerIn: parent
                            text: sRow.current ? "Active" : "Resume"
                            font.family: "FiraCode Nerd Font"
                            font.pixelSize: 10
                            font.weight: Font.DemiBold
                            color: sRow.current ? "#FF626A" : (sMa.containsMouse ? "#151515" : "#E6E6E6")
                        }
                    }

                    // second click within 3 s confirms; a session in use cannot be deleted
                    Rectangle {
                        id: del
                        property bool armed: false
                        visible: !sRow.current
                        Layout.preferredWidth: delLbl.implicitWidth + 14
                        Layout.preferredHeight: 24
                        radius: 8
                        color: armed ? "#ED313A" : (delMa.containsMouse ? "#34ED313A" : "#1CFFFFFF")
                        Accessible.role: Accessible.Button
                        Accessible.name: delLbl.text + " " + sRow.modelData.title
                        Text {
                            id: delLbl
                            anchors.centerIn: parent
                            text: del.armed ? "Sure?" : "Delete"
                            font.family: "FiraCode Nerd Font"
                            font.pixelSize: 10
                            font.weight: Font.DemiBold
                            color: del.armed ? "#151515" : (delMa.containsMouse ? "#FF626A" : "#C9C9C9")
                        }
                        Timer { interval: 3000; running: del.armed; onTriggered: del.armed = false }
                        MouseArea {
                            id: delMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (del.armed) pane.store.trashSession(sRow.modelData.id);
                                del.armed = !del.armed;
                            }
                        }
                    }
                }
            }
        }
    }
}
