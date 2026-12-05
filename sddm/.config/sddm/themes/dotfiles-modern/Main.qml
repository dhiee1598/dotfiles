import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15

Rectangle {
    id: root
    width: 1920
    height: 1080
    color: config.ink

    property date now: new Date()

    function submitLogin() {
        message.text = ""
        sddm.login(username.text, password.text, session.currentIndex)
    }

    function kanjiNumber(n) {
        var d = ["", "一", "二", "三", "四", "五", "六", "七", "八", "九"]
        return n < 10 ? d[n] : (n < 20 ? "" : d[Math.floor(n / 10)]) + "十" + d[n % 10]
    }

    function kanjiDate(date) {
        return kanjiNumber(date.getMonth() + 1) + "月" + kanjiNumber(date.getDate()) + "日　"
            + "日月火水木金土".charAt(date.getDay()) + "曜日"
    }

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: root.now = new Date()
    }

    Image {
        anchors.fill: parent
        source: Qt.resolvedUrl(config.background)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
    }

    // Dim the wallpaper so text keeps its contrast.
    Rectangle {
        anchors.fill: parent
        color: "#660a0a0a"
    }

    Text {
        anchors {
            right: parent.right
            rightMargin: 180
            verticalCenter: parent.verticalCenter
        }
        text: root.kanjiDate(root.now).split("").join("\n")
        color: config.alert
        font.family: config.serifFont
        font.pixelSize: 38
        horizontalAlignment: Text.AlignHCenter
    }

    component PillField: TextField {
        id: field
        Layout.fillWidth: true
        Layout.preferredHeight: 50
        color: config.text
        placeholderTextColor: config.muted
        selectionColor: config.accent
        selectedTextColor: config.ink
        horizontalAlignment: TextInput.AlignHCenter
        font.family: config.font
        font.pixelSize: 14
        background: Rectangle {
            radius: height / 2
            color: "#d00a0a0a"
            border.width: field.activeFocus ? 2 : 1
            border.color: field.activeFocus ? config.accent : "#33ececec"
        }
    }

    component PillButton: Button {
        id: control
        property color tint: config.accent
        property bool filled: false
        Layout.preferredHeight: 54
        leftPadding: 20
        rightPadding: 20
        font.family: config.font
        font.pixelSize: 13
        font.bold: true
        activeFocusOnTab: true
        Keys.onReturnPressed: clicked()
        Keys.onEnterPressed: clicked()
        contentItem: Text {
            text: control.text
            font: control.font
            color: control.filled ? config.ink : config.text
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
        background: Rectangle {
            radius: height / 2
            color: control.filled ? control.tint : (control.hovered ? "#e0232323" : "#d0151515")
            border.width: control.activeFocus ? 2 : 1
            border.color: control.activeFocus ? config.text : (control.hovered ? control.tint : "#33ececec")
        }
    }

    ColumnLayout {
        anchors.centerIn: parent
        width: 340
        spacing: 12

        Label {
            Layout.fillWidth: true
            text: Qt.formatTime(root.now, "hh:mm AP").slice(0, 5)
            color: config.text
            font.family: config.serifFont
            font.pixelSize: 100
            font.bold: true
            horizontalAlignment: Text.AlignHCenter
        }

        Label {
            Layout.fillWidth: true
            Layout.bottomMargin: 8
            text: Qt.formatDate(root.now, "dddd, MMMM d")
            color: config.alert
            font.family: config.font
            font.pixelSize: 22
            horizontalAlignment: Text.AlignHCenter
        }

        Image {
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: 120
            Layout.preferredHeight: 120
            Layout.bottomMargin: 8
            source: Qt.resolvedUrl(config.avatar)
            sourceSize: Qt.size(240, 240)
        }

        PillField {
            id: username
            text: userModel.lastUser
            placeholderText: "Username"
            onAccepted: password.forceActiveFocus()
            KeyNavigation.tab: password
        }

        PillField {
            id: password
            placeholderText: "Password"
            echoMode: TextInput.Password
            onAccepted: root.submitLogin()
            KeyNavigation.tab: loginButton
            Component.onCompleted: forceActiveFocus()
        }

        PillButton {
            id: loginButton
            Layout.fillWidth: true
            Layout.preferredHeight: 50
            text: "ログイン · Log in"
            filled: true
            onClicked: root.submitLogin()
            KeyNavigation.tab: session
        }

        Label {
            id: message
            Layout.fillWidth: true
            Layout.preferredHeight: 20
            color: config.alert
            font.family: config.font
            font.pixelSize: 13
            horizontalAlignment: Text.AlignHCenter
        }

        ComboBox {
            id: session
            Layout.fillWidth: true
            Layout.preferredHeight: 42
            model: sessionModel
            textRole: "name"
            currentIndex: sessionModel.lastIndex
            font.family: config.font
            font.pixelSize: 13
            KeyNavigation.tab: sleepButton
            indicator: Item {}
            background: Rectangle {
                radius: height / 2
                color: "#d0151515"
                border.width: session.activeFocus ? 2 : 1
                border.color: session.activeFocus ? config.accent : "#33ececec"
            }
            contentItem: Text {
                text: session.displayText + "  ▾"
                color: config.text
                font: session.font
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                elide: Text.ElideRight
            }
        }
    }

    RowLayout {
        spacing: 12
        anchors {
            horizontalCenter: parent.horizontalCenter
            bottom: parent.bottom
            bottomMargin: 40
        }

        PillButton {
            id: sleepButton
            text: "スリープ\nSleep"
            onClicked: sddm.suspend()
            KeyNavigation.tab: restartButton
        }

        PillButton {
            id: restartButton
            text: "再起動\nRestart"
            tint: config.alert
            onClicked: sddm.reboot()
            KeyNavigation.tab: powerButton
        }

        PillButton {
            id: powerButton
            text: "電源オフ\nPower off"
            tint: config.alert
            onClicked: sddm.powerOff()
            KeyNavigation.tab: username
        }
    }

    Connections {
        target: sddm
        function onLoginFailed() {
            password.text = ""
            message.text = "Login failed. Check the password and try again."
            password.forceActiveFocus()
        }
    }
}
