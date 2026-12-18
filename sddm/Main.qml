// SDDM login theme: wallpaper background, dark acrylic panel with a 1px white
// border. Based on the maldives theme shipped with SDDM (MIT, (c) 2013
// Abdurrahman AVCI). The background is synced from the desktop wallpaper by
// hypr/scripts/sddm-background.fish.

import QtQuick 2.0
import SddmComponents 2.0

Rectangle {
    id: container
    width: 640
    height: 480
    color: "#0d1117"   // shows while the background loads or if it is missing

    LayoutMirroring.enabled: Qt.locale().textDirection == Qt.RightToLeft
    LayoutMirroring.childrenInherit: true

    property int sessionIndex: session.index

    TextConstants { id: textConstants }

    Connections {
        target: sddm

        function onLoginSucceeded() {
            errorMessage.color = "steelblue"
            errorMessage.text = textConstants.loginSucceeded
        }
        function onLoginFailed() {
            password.text = ""
            errorMessage.color = "red"
            errorMessage.text = textConstants.loginFailed
        }
        function onInformationMessage(message) {
            errorMessage.color = "red"
            errorMessage.text = message
        }
    }

    Background {
        anchors.fill: parent
        source: Qt.resolvedUrl(config.background)
        fillMode: Image.PreserveAspectCrop
        onStatusChanged: {
            if (status == Image.Error)
                visible = false   // fall back to the dark container color
        }
    }

    Clock {
        id: clock
        anchors.margins: 5
        anchors.top: parent.top; anchors.right: parent.right
        color: "white"
        timeFont.family: "JetBrainsMono Nerd Font"
    }

    Rectangle {
        anchors.centerIn: parent
        width: Math.max(320, mainColumn.implicitWidth + 50)
        height: Math.max(320, mainColumn.implicitHeight + 50)
        radius: 10
        border.color: "white"
        border.width: 1
        color: "#A6000000"   // translucent black, the wallpaper shows through

        Column {
            id: mainColumn
            anchors.centerIn: parent
            spacing: 12

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                color: "white"
                verticalAlignment: Text.AlignVCenter
                height: text.implicitHeight
                width: parent.width
                text: textConstants.welcomeText.arg(sddm.hostName)
                wrapMode: Text.WordWrap
                font.pixelSize: 24
                font.family: "JetBrainsMono Nerd Font"
                elide: Text.ElideRight
                horizontalAlignment: Text.AlignHCenter
            }

            Column {
                width: parent.width
                spacing: 4

                Text {
                    id: lblName
                    width: parent.width
                    color: "white"
                    text: textConstants.userName
                    font.bold: true
                    font.pixelSize: 12
                }

                TextBox {
                    id: name
                    width: parent.width; height: 30
                    text: userModel.lastUser
                    font.pixelSize: 14

                    KeyNavigation.backtab: rebootButton; KeyNavigation.tab: password

                    Keys.onPressed: function (event) {
                        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                            sddm.login(name.text, password.text, sessionIndex)
                            event.accepted = true
                        }
                    }
                }
            }

            Column {
                width: parent.width
                spacing: 4

                Text {
                    id: lblPassword
                    width: parent.width
                    color: "white"
                    text: textConstants.password
                    font.bold: true
                    font.pixelSize: 12
                }

                PasswordBox {
                    id: password
                    width: parent.width; height: 30
                    font.pixelSize: 14

                    KeyNavigation.backtab: name; KeyNavigation.tab: session

                    Keys.onPressed: function (event) {
                        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                            sddm.login(name.text, password.text, sessionIndex)
                            event.accepted = true
                        }
                    }
                }
            }

            Row {
                spacing: 4
                width: parent.width
                z: 100

                Column {
                    z: 100
                    width: parent.width * 0.6
                    spacing: 4

                    Text {
                        id: lblSession
                        width: parent.width
                        color: "white"
                        text: textConstants.session
                        wrapMode: TextEdit.WordWrap
                        font.bold: true
                        font.pixelSize: 12
                    }

                    ComboBox {
                        id: session
                        width: parent.width; height: 30
                        font.pixelSize: 14

                        model: sessionModel
                        index: sessionModel.lastIndex

                        KeyNavigation.backtab: password; KeyNavigation.tab: layoutBox
                    }
                }

                Column {
                    z: 101
                    width: parent.width * 0.4
                    spacing: 4

                    visible: keyboard.enabled && keyboard.layouts.length > 0

                    Text {
                        id: lblLayout
                        width: parent.width
                        color: "white"
                        text: textConstants.layout
                        wrapMode: TextEdit.WordWrap
                        font.bold: true
                        font.pixelSize: 12
                    }

                    LayoutBox {
                        id: layoutBox
                        width: parent.width; height: 30
                        font.pixelSize: 14

                        KeyNavigation.backtab: session; KeyNavigation.tab: loginButton
                    }
                }
            }

            Column {
                width: parent.width

                Text {
                    id: errorMessage
                    anchors.horizontalCenter: parent.horizontalCenter
                    color: "white"
                    text: textConstants.prompt
                    font.pixelSize: 10
                }
            }

            Row {
                spacing: 4
                anchors.horizontalCenter: parent.horizontalCenter
                property int btnWidth: Math.max(loginButton.implicitWidth,
                                                shutdownButton.implicitWidth,
                                                rebootButton.implicitWidth, 80) + 8

                Button {
                    id: loginButton
                    text: textConstants.login
                    width: parent.btnWidth

                    onClicked: sddm.login(name.text, password.text, sessionIndex)

                    KeyNavigation.backtab: layoutBox; KeyNavigation.tab: shutdownButton
                }

                Button {
                    id: shutdownButton
                    text: textConstants.shutdown
                    width: parent.btnWidth

                    onClicked: sddm.powerOff()

                    KeyNavigation.backtab: loginButton; KeyNavigation.tab: rebootButton
                }

                Button {
                    id: rebootButton
                    text: textConstants.reboot
                    width: parent.btnWidth

                    onClicked: sddm.reboot()

                    KeyNavigation.backtab: shutdownButton; KeyNavigation.tab: name
                }
            }
        }
    }

    Component.onCompleted: {
        if (name.text == "")
            name.focus = true
        else
            password.focus = true
    }
}
