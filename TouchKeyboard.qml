import QtQuick
import QtQuick.Layouts

Item {
    id: root

    property bool open: false
    property bool usernameMode: false
    property string enterLabel: "下一步"

    signal keyPressed(string ch)
    signal backspacePressed()
    signal enterPressed()
    signal hideRequested()

    property int mode: 0 // 0=lower, 1=upper, 2=num/sym, 3=ext sym

    readonly property var rowsLower: [
        ["q", "w", "e", "r", "t", "y", "u", "i", "o", "p"],
        ["a", "s", "d", "f", "g", "h", "j", "k", "l"],
        ["SHIFT", "z", "x", "c", "v", "b", "n", "m", "BS"]
    ]
    readonly property var rowsUpper: [
        ["Q", "W", "E", "R", "T", "Y", "U", "I", "O", "P"],
        ["A", "S", "D", "F", "G", "H", "J", "K", "L"],
        ["SHIFT", "Z", "X", "C", "V", "B", "N", "M", "BS"]
    ]
    readonly property var rowsNum: [
        ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"],
        ["-", "_", "/", ":", ";", "(", ")", "$", "&", "@"],
        ["SYM", ".", ",", "?", "!", "'", "+", "*", "BS"]
    ]
    readonly property var rowsSym: [
        ["[", "]", "{", "}", "#", "%", "^", "=", "~", "|"],
        ["\\", "<", ">", "`", "\"", "!", "@", "#", "$", "%"],
        ["NUM", "-", "_", ".", ",", ":", ";", "/", "BS"]
    ]

    function currentRows() {
        if (usernameMode) {
            return mode === 2 ? [
                ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"],
                ["-", "_", "a", "b", "c", "d", "e", "f", "g", "h"],
                ["_", "i", "j", "k", "l", "m", "n", "o", "BS"]
            ] : [
                ["q", "w", "e", "r", "t", "y", "u", "i", "o", "p"],
                ["a", "s", "d", "f", "g", "h", "j", "k", "l"],
                ["_", "z", "x", "c", "v", "b", "n", "m", "BS"]
            ]
        }
        if (mode === 1) return rowsUpper
        if (mode === 2) return rowsNum
        if (mode === 3) return rowsSym
        return rowsLower
    }

    onUsernameModeChanged: {
        if (usernameMode && mode !== 0 && mode !== 2) {
            mode = 0
        }
    }

    implicitHeight: open ? kbCard.implicitHeight : 0
    height: open ? kbCard.implicitHeight : 0
    visible: height > 1
    clip: true

    Behavior on height {
        NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
    }

    Rectangle {
        id: kbCard
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        implicitHeight: kbCol.implicitHeight + 24
        color: "#0C1524"
        border.width: 1
        border.color: "#1F334D"

        ColumnLayout {
            id: kbCol
            anchors {
                left: parent.left
                right: parent.right
                top: parent.top
                leftMargin: 8
                rightMargin: 8
                topMargin: 8
            }
            spacing: 7

            // Top mini bar with quick dismiss
            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                Rectangle {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.fillWidth: true
                    height: 1
                    color: "transparent"
                }

                Rectangle {
                    width: 44
                    height: 4
                    radius: 2
                    color: "#355070"
                    Layout.alignment: Qt.AlignHCenter
                }

                Item {
                    Layout.fillWidth: true
                    implicitHeight: 22

                    Rectangle {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        width: 48
                        height: 22
                        radius: 11
                        color: hideMouse.pressed ? "#263B58" : "#16253A"

                        Text {
                            anchors.centerIn: parent
                            text: "▾"
                            color: "#94A3B8"
                            font.pixelSize: 14
                            font.bold: true
                        }

                        MouseArea {
                            id: hideMouse
                            anchors.fill: parent
                            onClicked: root.hideRequested()
                        }
                    }
                }
            }

            Repeater {
                model: root.currentRows()

                delegate: RowLayout {
                    id: rowLayout
                    required property var modelData
                    required property int index
                    Layout.fillWidth: true
                    Layout.leftMargin: (rowLayout.index === 1 && modelData.length === 9) ? 14 : 0
                    Layout.rightMargin: (rowLayout.index === 1 && modelData.length === 9) ? 14 : 0
                    spacing: 5

                    Repeater {
                        model: rowLayout.modelData

                        delegate: Rectangle {
                            id: keyRect
                            required property string modelData
                            readonly property bool isSpecial: modelData === "SHIFT" || modelData === "BS" || modelData === "SYM" || modelData === "NUM" || modelData === "123" || modelData === "ABC"
                            readonly property bool isShiftActive: modelData === "SHIFT" && root.mode === 1

                            Layout.fillWidth: true
                            Layout.preferredWidth: isSpecial ? 1.45 : 1.0
                            Layout.preferredHeight: 44
                            radius: 9
                            color: keyMouse.pressed
                                ? "#22D3EE"
                                : (isShiftActive
                                    ? "#0E7490"
                                    : (isSpecial ? "#182940" : "#1E2F47"))
                            border.width: 1
                            border.color: keyMouse.pressed ? "#67E8F9" : "#283E5C"

                            Text {
                                anchors.centerIn: parent
                                text: {
                                    if (keyRect.modelData === "SHIFT") return "⇧"
                                    if (keyRect.modelData === "BS") return "⌫"
                                    if (keyRect.modelData === "SYM") return "#+="
                                    if (keyRect.modelData === "NUM") return "123"
                                    return keyRect.modelData
                                }
                                color: keyMouse.pressed ? "#06111F" : "#F1F5F9"
                                font.pixelSize: keyRect.isSpecial ? 14 : 18
                                font.weight: keyRect.isSpecial ? Font.DemiBold : Font.Medium
                            }

                            Timer {
                                id: repeatTimer
                                interval: 75
                                repeat: true
                                onTriggered: {
                                    if (keyRect.modelData === "BS") {
                                        root.backspacePressed()
                                    }
                                }
                            }

                            Timer {
                                id: repeatDelay
                                interval: 380
                                repeat: false
                                onTriggered: repeatTimer.start()
                            }

                            MouseArea {
                                id: keyMouse
                                anchors.fill: parent
                                onPressed: {
                                    if (keyRect.modelData === "BS") {
                                        root.backspacePressed()
                                        repeatDelay.start()
                                    }
                                }
                                onReleased: {
                                    repeatDelay.stop()
                                    repeatTimer.stop()
                                }
                                onCanceled: {
                                    repeatDelay.stop()
                                    repeatTimer.stop()
                                }
                                onClicked: {
                                    var k = keyRect.modelData
                                    if (k === "BS") {
                                        return
                                    } else if (k === "SHIFT") {
                                        root.mode = (root.mode === 1) ? 0 : 1
                                    } else if (k === "123" || k === "NUM") {
                                        root.mode = 2
                                    } else if (k === "SYM") {
                                        root.mode = 3
                                    } else if (k === "ABC") {
                                        root.mode = 0
                                    } else {
                                        root.keyPressed(k)
                                        if (!root.usernameMode && root.mode === 1) {
                                            root.mode = 0
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // Bottom action row
            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                Rectangle {
                    Layout.preferredWidth: 74
                    Layout.preferredHeight: 44
                    radius: 9
                    color: modeMouse.pressed ? "#22D3EE" : "#182940"
                    border.width: 1
                    border.color: "#283E5C"

                    Text {
                        anchors.centerIn: parent
                        text: root.mode >= 2 ? "ABC" : "123"
                        color: modeMouse.pressed ? "#06111F" : "#E2E8F0"
                        font.pixelSize: 14
                        font.weight: Font.DemiBold
                    }

                    MouseArea {
                        id: modeMouse
                        anchors.fill: parent
                        onClicked: root.mode = (root.mode >= 2) ? 0 : 2
                    }
                }

                Rectangle {
                    Layout.preferredWidth: 44
                    Layout.preferredHeight: 44
                    radius: 9
                    color: underMouse.pressed ? "#22D3EE" : "#1E2F47"
                    border.width: 1
                    border.color: "#283E5C"

                    Text {
                        anchors.centerIn: parent
                        text: root.usernameMode ? "_" : "-"
                        color: underMouse.pressed ? "#06111F" : "#F1F5F9"
                        font.pixelSize: 18
                        font.weight: Font.Medium
                    }

                    MouseArea {
                        id: underMouse
                        anchors.fill: parent
                        onClicked: root.keyPressed(root.usernameMode ? "_" : "-")
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 44
                    radius: 9
                    color: spaceMouse.pressed ? "#22D3EE" : "#1E2F47"
                    border.width: 1
                    border.color: "#283E5C"

                    Text {
                        anchors.centerIn: parent
                        text: root.usernameMode ? "-" : "Space"
                        color: spaceMouse.pressed ? "#06111F" : "#94A3B8"
                        font.pixelSize: 14
                        font.weight: Font.Medium
                    }

                    MouseArea {
                        id: spaceMouse
                        anchors.fill: parent
                        onClicked: root.keyPressed(root.usernameMode ? "-" : " ")
                    }
                }

                Rectangle {
                    Layout.preferredWidth: 96
                    Layout.preferredHeight: 44
                    radius: 9
                    color: enterMouse.pressed ? "#06B6D4" : "#0891B2"
                    border.width: 1
                    border.color: "#22D3EE"

                    Text {
                        anchors.centerIn: parent
                        text: root.enterLabel
                        color: "#FFFFFF"
                        font.pixelSize: 14
                        font.weight: Font.Bold
                    }

                    MouseArea {
                        id: enterMouse
                        anchors.fill: parent
                        onClicked: root.enterPressed()
                    }
                }
            }
        }
    }
}
