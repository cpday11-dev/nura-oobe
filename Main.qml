import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Window {
    id: win

    width: 480
    height: 772
    visible: true
    visibility: oobe.previewMode ? Window.Windowed : Window.FullScreen
    color: "#070D19"
    title: "Nura Setup"

    property int step: Math.max(0, Math.min(4, typeof initialStep === "number" ? initialStep : 0))
    property string activeField: (oobe.previewMode && step === 1) ? "username" : "" // "username" | "password" | "confirmPassword" | "fdePassphrase" | "fdeConfirm"
    Component.onCompleted: {
        if (oobe.previewMode && step === 1) {
            openField("username")
        }
    }
    property bool showPassword: false
    property bool showFdePassword: false

    function t(zhCn, zhTw, en) {
        return oobe.trText(zhCn, zhTw, en)
    }

    function openField(fieldName) {
        activeField = fieldName
        touchKb.usernameMode = (fieldName === "username")
        touchKb.open = true
    }

    function closeKeyboard() {
        activeField = ""
        touchKb.open = false
    }

    function appendChar(ch) {
        if (activeField === "username") {
            if (oobe.username.length < 32) {
                oobe.username = oobe.username + ch.toLowerCase()
            }
        } else if (activeField === "password") {
            oobe.password = oobe.password + ch
        } else if (activeField === "confirmPassword") {
            oobe.confirmPassword = oobe.confirmPassword + ch
        } else if (activeField === "fdePassphrase") {
            oobe.fdePassphrase = oobe.fdePassphrase + ch
        } else if (activeField === "fdeConfirm") {
            oobe.fdeConfirm = oobe.fdeConfirm + ch
        }
    }

    function deleteChar() {
        if (activeField === "username" && oobe.username.length > 0) {
            oobe.username = oobe.username.slice(0, -1)
        } else if (activeField === "password" && oobe.password.length > 0) {
            oobe.password = oobe.password.slice(0, -1)
        } else if (activeField === "confirmPassword" && oobe.confirmPassword.length > 0) {
            oobe.confirmPassword = oobe.confirmPassword.slice(0, -1)
        } else if (activeField === "fdePassphrase" && oobe.fdePassphrase.length > 0) {
            oobe.fdePassphrase = oobe.fdePassphrase.slice(0, -1)
        } else if (activeField === "fdeConfirm" && oobe.fdeConfirm.length > 0) {
            oobe.fdeConfirm = oobe.fdeConfirm.slice(0, -1)
        }
    }

    function handleEnterKey() {
        if (activeField === "username") {
            openField("password")
        } else if (activeField === "password") {
            openField("confirmPassword")
        } else if (activeField === "confirmPassword") {
            closeKeyboard()
            if (oobe.usernameValid && oobe.passwordValid) {
                step = 2
            }
        } else if (activeField === "fdePassphrase") {
            openField("fdeConfirm")
        } else if (activeField === "fdeConfirm") {
            closeKeyboard()
            if (oobe.fdeValid) {
                step = 3
            }
        } else {
            closeKeyboard()
        }
    }

    // Support physical USB keyboards seamlessly alongside the built-in touch keyboard
    Item {
        id: keyCatcher
        anchors.fill: parent
        focus: true
        Keys.onPressed: function(event) {
            if (win.activeField.length === 0) {
                return
            }
            if (event.key === Qt.Key_Backspace) {
                win.deleteChar()
                event.accepted = true
            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                win.handleEnterKey()
                event.accepted = true
            } else if (event.key === Qt.Key_Escape) {
                win.closeKeyboard()
                event.accepted = true
            } else if (event.text && event.text.length === 1 && event.text.charCodeAt(0) >= 32) {
                win.appendChar(event.text)
                event.accepted = true
            }
        }
    }

    // Layered dark aurora background
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: "#070D19" }
            GradientStop { position: 0.55; color: "#0C1829" }
            GradientStop { position: 1.0; color: "#091F2C" }
        }
    }

    // Subtle top-right and bottom-left ambient glow discs
    Rectangle {
        width: 340
        height: 340
        radius: 170
        x: win.width - 170
        y: -110
        color: "#0EA5E9"
        opacity: 0.11
    }

    Rectangle {
        width: 300
        height: 300
        radius: 150
        x: -110
        y: win.height - 200
        color: "#14B8A6"
        opacity: 0.10
    }

    // Reusable field card component
    component InputCard: Rectangle {
        id: fieldRoot
        property string label: ""
        property string placeholder: ""
        property string value: ""
        property bool isSecret: false
        property bool revealSecret: false
        property bool active: false
        property bool hasError: false
        property string fieldId: ""
        signal toggleReveal()

        Layout.fillWidth: true
        implicitHeight: 68
        radius: 14
        color: active ? "#13263E" : "#0F1D30"
        border.width: active ? 2 : 1
        border.color: hasError ? "#F87171" : (active ? "#22D3EE" : "#223650")

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 14
            anchors.rightMargin: 12
            spacing: 8

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 3

                Text {
                    text: fieldRoot.label
                    color: fieldRoot.active ? "#67E8F9" : "#94A3B8"
                    font.pixelSize: 12
                    font.weight: Font.Medium
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 1

                    Text {
                        Layout.maximumWidth: fieldRoot.width - (fieldRoot.isSecret ? 92 : 36)
                        elide: Text.ElideLeft
                        text: {
                            if (fieldRoot.value.length === 0) {
                                return fieldRoot.placeholder
                            }
                            if (fieldRoot.isSecret && !fieldRoot.revealSecret) {
                                return "•".repeat(fieldRoot.value.length)
                            }
                            return fieldRoot.value
                        }
                        color: fieldRoot.value.length === 0 ? "#475569" : "#F8FAFC"
                        font.pixelSize: 16
                        font.weight: Font.Medium
                    }

                    Rectangle {
                        visible: fieldRoot.active && fieldRoot.value.length > 0
                        width: 2
                        height: 18
                        radius: 1
                        color: "#22D3EE"
                        SequentialAnimation on opacity {
                            running: fieldRoot.active && fieldRoot.value.length > 0
                            loops: Animation.Infinite
                            NumberAnimation { from: 1.0; to: 0.15; duration: 500 }
                            NumberAnimation { from: 0.15; to: 1.0; duration: 500 }
                        }
                    }

                    Item { Layout.fillWidth: true }
                }
            }

            Rectangle {
                visible: fieldRoot.isSecret
                width: 44
                height: 30
                radius: 8
                color: eyeArea.pressed ? "#263B58" : "#182B44"

                Text {
                    anchors.centerIn: parent
                    text: fieldRoot.revealSecret ? win.t("隐藏", "隱藏", "Hide") : win.t("显示", "顯示", "Show")
                    color: "#94A3B8"
                    font.pixelSize: 11
                    font.weight: Font.Medium
                }

                MouseArea {
                    id: eyeArea
                    anchors.fill: parent
                    onClicked: fieldRoot.toggleReveal()
                }
            }
        }

        MouseArea {
            anchors.fill: parent
            anchors.rightMargin: fieldRoot.isSecret ? 56 : 0
            onClicked: win.openField(fieldRoot.fieldId)
        }
    }

    component PrimaryButton: Rectangle {
        id: btnRoot
        property string text: ""
        property bool enabledBtn: true
        signal clicked()

        Layout.fillWidth: true
        implicitHeight: 50
        radius: 14
        opacity: enabledBtn ? 1.0 : 0.42
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: btnMouse.pressed && btnRoot.enabledBtn ? "#0284C7" : "#0EA5E9" }
            GradientStop { position: 1.0; color: btnMouse.pressed && btnRoot.enabledBtn ? "#0D9488" : "#14B8A6" }
        }

        Text {
            anchors.centerIn: parent
            text: btnRoot.text
            color: "#FFFFFF"
            font.pixelSize: 16
            font.weight: Font.Bold
        }

        MouseArea {
            id: btnMouse
            anchors.fill: parent
            enabled: btnRoot.enabledBtn
            onClicked: btnRoot.clicked()
        }
    }

    component SecondaryButton: Rectangle {
        id: secRoot
        property string text: ""
        property bool enabledBtn: true
        signal clicked()

        Layout.fillWidth: true
        implicitHeight: 50
        radius: 14
        opacity: enabledBtn ? 1.0 : 0.42
        color: secMouse.pressed && secRoot.enabledBtn ? "#1E344F" : "#122136"
        border.width: 1
        border.color: "#28415F"

        Text {
            anchors.centerIn: parent
            text: secRoot.text
            color: "#E2E8F0"
            font.pixelSize: 15
            font.weight: Font.DemiBold
        }

        MouseArea {
            id: secMouse
            anchors.fill: parent
            enabled: secRoot.enabledBtn
            onClicked: secRoot.clicked()
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        // Top Safe Area (clears Coolpad CPDAY11 y=14..62px punch-hole camera cutout)
        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: 52
        }

        // Top Header: Brand + Step Indicator + Quick Language Toggle
        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 22
            Layout.rightMargin: 22
            Layout.bottomMargin: 10
            spacing: 10

            Image {
                source: "qrc:/qt/qml/NuraOobe/nura-emblem.svg"
                Layout.preferredWidth: 28
                Layout.preferredHeight: 28
                sourceSize.width: 64
                sourceSize.height: 64
                smooth: true
            }

            Text {
                text: "Nura"
                color: "#F8FAFC"
                font.pixelSize: 17
                font.weight: Font.Bold
            }

            // Step indicator pills
            Row {
                Layout.alignment: Qt.AlignVCenter
                Layout.leftMargin: 8
                spacing: 6

                Repeater {
                    model: 5
                    delegate: Rectangle {
                        required property int index
                        width: index === win.step ? 22 : 7
                        height: 7
                        radius: 4
                        color: index === win.step
                            ? "#22D3EE"
                            : (index < win.step ? "#0D9488" : "#253952")
                        Behavior on width { NumberAnimation { duration: 180 } }
                    }
                }
            }

            Item { Layout.fillWidth: true }

            // Quick language switcher always accessible on steps 0..3
            Rectangle {
                visible: win.step < 4
                width: langPillLabel.implicitWidth + 20
                height: 28
                radius: 14
                color: langPillArea.pressed ? "#1D3550" : "#112238"
                border.width: 1
                border.color: "#274160"

                Text {
                    id: langPillLabel
                    anchors.centerIn: parent
                    text: oobe.language === "zh_CN" ? "简中" : (oobe.language === "zh_TW" ? "繁中" : "EN")
                    color: "#BAE6FD"
                    font.pixelSize: 12
                    font.weight: Font.DemiBold
                }

                MouseArea {
                    id: langPillArea
                    anchors.fill: parent
                    onClicked: {
                        if (oobe.language === "zh_CN") oobe.language = "en_US"
                        else if (oobe.language === "en_US") oobe.language = "zh_TW"
                        else oobe.language = "zh_CN"
                    }
                }
            }
        }

        // Scrollable step body
        Flickable {
            id: bodyFlick
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentWidth: width
            contentHeight: contentContainer.implicitHeight + 24
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            ColumnLayout {
                id: contentContainer
                width: bodyFlick.width - 44
                x: 22
                y: 8
                spacing: 16

                // =========================================================
                // STEP 0: Welcome & Language Selection
                // =========================================================
                ColumnLayout {
                    visible: win.step === 0
                    Layout.fillWidth: true
                    spacing: 16

                    Item { Layout.preferredHeight: 6 }

                    Rectangle {
                        Layout.alignment: Qt.AlignHCenter
                        width: 82
                        height: 82
                        radius: 24
                        color: "#112238"
                        border.width: 1
                        border.color: "#1E3A5F"

                        Image {
                            anchors.centerIn: parent
                            width: 66
                            height: 66
                            source: "qrc:/qt/qml/NuraOobe/nura-emblem.svg"
                            sourceSize.width: 128
                            sourceSize.height: 128
                            smooth: true
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        text: win.t("欢迎使用 Nura", "歡迎使用 Nura", "Welcome to Nura")
                        color: "#F8FAFC"
                        font.pixelSize: 27
                        font.weight: Font.Bold
                        wrapMode: Text.WordWrap
                    }

                    Text {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        text: win.t(
                            "Coolpad CPDAY11 · 主线 Linux 7.4 不可变系统\n请选择您的系统语言以开始初始化配置",
                            "Coolpad CPDAY11 · 主線 Linux 7.4 不可變系統\n請選擇您的系統語言以開始初始化設定",
                            "Coolpad CPDAY11 · Mainline Linux 7.4 Immutable OS\nChoose your system language to get started"
                        )
                        color: "#94A3B8"
                        font.pixelSize: 14
                        lineHeight: 1.4
                        wrapMode: Text.WordWrap
                    }

                    // Language option cards
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.topMargin: 8
                        spacing: 10

                        Repeater {
                            model: [
                                { code: "zh_CN", title: "简体中文", sub: "中国大陆 · Asia/Shanghai" },
                                { code: "zh_TW", title: "繁體中文", sub: "台灣 / 香港 · Asia/Taipei" },
                                { code: "en_US", title: "English", sub: "United States · UTC" }
                            ]

                            delegate: Rectangle {
                                required property var modelData
                                readonly property bool selected: oobe.language === modelData.code

                                Layout.fillWidth: true
                                implicitHeight: 66
                                radius: 16
                                color: selected ? "#123047" : "#0E1C2E"
                                border.width: selected ? 2 : 1
                                border.color: selected ? "#22D3EE" : "#1F344E"

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 16
                                    anchors.rightMargin: 16
                                    spacing: 12

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 2

                                        Text {
                                            text: modelData.title
                                            color: "#F8FAFC"
                                            font.pixelSize: 17
                                            font.weight: Font.Bold
                                        }

                                        Text {
                                            text: modelData.sub
                                            color: selected ? "#A5F3FC" : "#64748B"
                                            font.pixelSize: 12
                                        }
                                    }

                                    Rectangle {
                                        width: 24
                                        height: 24
                                        radius: 12
                                        color: selected ? "#22D3EE" : "transparent"
                                        border.width: 2
                                        border.color: selected ? "#22D3EE" : "#334E68"

                                        Text {
                                            visible: selected
                                            anchors.centerIn: parent
                                            text: "✓"
                                            color: "#06111F"
                                            font.pixelSize: 14
                                            font.weight: Font.Bold
                                        }
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: oobe.language = modelData.code
                                }
                            }
                        }
                    }

                    PrimaryButton {
                        Layout.topMargin: 10
                        text: win.t("开始配置", "開始設定", "Get Started")
                        onClicked: {
                            win.step = 1
                            win.openField("username")
                        }
                    }
                }

                // =========================================================
                // STEP 1: Create Local Account
                // =========================================================
                ColumnLayout {
                    visible: win.step === 1
                    Layout.fillWidth: true
                    spacing: 12

                    Text {
                        Layout.fillWidth: true
                        text: win.t("创建本地账户", "建立本機帳戶", "Create Your Account")
                        color: "#F8FAFC"
                        font.pixelSize: 23
                        font.weight: Font.Bold
                    }

                    Text {
                        Layout.fillWidth: true
                        text: win.t(
                            "用于登录桌面、管理员授权以及 USB/SSH 远程连接。",
                            "用於登入桌面、管理員授權以及 USB/SSH 遠端連線。",
                            "Used to sign in, authorize admin tasks, and connect via SSH."
                        )
                        color: "#94A3B8"
                        font.pixelSize: 13
                        wrapMode: Text.WordWrap
                    }

                    InputCard {
                        label: win.t("用户名", "使用者名稱", "Username")
                        placeholder: win.t("例如：nura 或 alex（仅小写字母/数字）", "例如：nura 或 alex（僅小寫字母/數字）", "e.g. nura or alex (lowercase)")
                        value: oobe.username
                        active: win.activeField === "username"
                        hasError: oobe.usernameError.length > 0
                        fieldId: "username"
                    }

                    Text {
                        visible: oobe.usernameError.length > 0
                        Layout.fillWidth: true
                        text: oobe.usernameError
                        color: "#FCA5A5"
                        font.pixelSize: 12
                        wrapMode: Text.WordWrap
                    }

                    InputCard {
                        label: win.t("账户密码（至少 4 位）", "帳戶密碼（至少 4 位）", "Password (min 4 chars)")
                        placeholder: win.t("点击输入登录密码", "點擊輸入登入密碼", "Tap to enter password")
                        value: oobe.password
                        isSecret: true
                        revealSecret: win.showPassword
                        active: win.activeField === "password"
                        hasError: oobe.passwordError.length > 0 && oobe.password.length > 0
                        fieldId: "password"
                        onToggleReveal: win.showPassword = !win.showPassword
                    }

                    InputCard {
                        label: win.t("确认密码", "確認密碼", "Confirm Password")
                        placeholder: win.t("再次输入以确认", "再次輸入以確認", "Re-enter password")
                        value: oobe.confirmPassword
                        isSecret: true
                        revealSecret: win.showPassword
                        active: win.activeField === "confirmPassword"
                        hasError: oobe.passwordError.length > 0 && oobe.confirmPassword.length > 0
                        fieldId: "confirmPassword"
                        onToggleReveal: win.showPassword = !win.showPassword
                    }

                    Text {
                        visible: oobe.passwordError.length > 0
                        Layout.fillWidth: true
                        text: oobe.passwordError
                        color: "#FCA5A5"
                        font.pixelSize: 12
                        wrapMode: Text.WordWrap
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.topMargin: 6
                        spacing: 10

                        SecondaryButton {
                            Layout.preferredWidth: 110
                            Layout.fillWidth: false
                            text: win.t("上一步", "上一步", "Back")
                            onClicked: {
                                win.closeKeyboard()
                                win.step = 0
                            }
                        }

                        PrimaryButton {
                            enabledBtn: oobe.usernameValid && oobe.passwordValid
                            text: win.t("下一步", "下一步", "Continue")
                            onClicked: {
                                win.closeKeyboard()
                                win.step = 2
                            }
                        }
                    }
                }

                // =========================================================
                // STEP 2: Disk Encryption (Optional LUKS2 Passphrase)
                // =========================================================
                ColumnLayout {
                    visible: win.step === 2
                    Layout.fillWidth: true
                    spacing: 14

                    Text {
                        Layout.fillWidth: true
                        text: win.t("数据分区加密", "資料分割區加密", "Disk Encryption")
                        color: "#F8FAFC"
                        font.pixelSize: 23
                        font.weight: Font.Bold
                    }

                    Text {
                        Layout.fillWidth: true
                        text: win.t(
                            "用户数据分区已启用 LUKS2 全盘加密。您可以选择设置开机解锁密码，或保持跳过以便开机自动解锁。",
                            "使用者資料分割區已啟用 LUKS2 全磁碟加密。您可以設定開機解鎖密碼，或保持略過以自動解鎖。",
                            "User data lives on an encrypted LUKS2 volume. You can set a boot passphrase now or skip for automatic unlock."
                        )
                        color: "#94A3B8"
                        font.pixelSize: 13
                        lineHeight: 1.4
                        wrapMode: Text.WordWrap
                    }

                    // Toggle card
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: fdeRow.implicitHeight + 28
                        radius: 16
                        color: oobe.enableFde ? "#123047" : "#0E1C2E"
                        border.width: 1
                        border.color: oobe.enableFde ? "#22D3EE" : "#1F344E"

                        RowLayout {
                            id: fdeRow
                            anchors.fill: parent
                            anchors.margins: 14
                            spacing: 12

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 3

                                Text {
                                    text: win.t("启用开机解锁密码", "啟用開機解鎖密碼", "Require passphrase at boot")
                                    color: "#F8FAFC"
                                    font.pixelSize: 15
                                    font.weight: Font.DemiBold
                                }

                                Text {
                                    Layout.fillWidth: true
                                    wrapMode: Text.WordWrap
                                    text: oobe.enableFde
                                        ? win.t("每次重启需在解锁界面输入该密码", "每次重新啟動須在解鎖畫面輸入該密碼", "Prompted on screen on every boot")
                                        : win.t("当前：跳过设置，开机自动解锁（推荐尝鲜）", "目前：略過設定，開機自動解鎖", "Currently skipped: unlocks automatically at boot")
                                    color: "#94A3B8"
                                    font.pixelSize: 12
                                }
                            }

                            // Custom crisp pill toggle
                            Rectangle {
                                width: 52
                                height: 30
                                radius: 15
                                color: oobe.enableFde ? "#06B6D4" : "#24374F"

                                Rectangle {
                                    width: 24
                                    height: 24
                                    radius: 12
                                    y: 3
                                    x: oobe.enableFde ? 25 : 3
                                    color: "#FFFFFF"
                                    Behavior on x { NumberAnimation { duration: 150 } }
                                }
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                oobe.enableFde = !oobe.enableFde
                                if (oobe.enableFde) {
                                    win.openField("fdePassphrase")
                                } else {
                                    win.closeKeyboard()
                                }
                            }
                        }
                    }

                    InputCard {
                        visible: oobe.enableFde
                        label: win.t("磁盘解锁密码（至少 4 位）", "磁碟解鎖密碼（至少 4 位）", "Boot Passphrase (min 4 chars)")
                        placeholder: win.t("点击输入磁盘加密密码", "點擊輸入磁碟加密密碼", "Tap to enter boot passphrase")
                        value: oobe.fdePassphrase
                        isSecret: true
                        revealSecret: win.showFdePassword
                        active: win.activeField === "fdePassphrase"
                        hasError: oobe.fdeError.length > 0 && oobe.fdePassphrase.length > 0
                        fieldId: "fdePassphrase"
                        onToggleReveal: win.showFdePassword = !win.showFdePassword
                    }

                    InputCard {
                        visible: oobe.enableFde
                        label: win.t("确认解锁密码", "確認解鎖密碼", "Confirm Passphrase")
                        placeholder: win.t("再次输入磁盘解锁密码", "再次輸入磁碟解鎖密碼", "Re-enter passphrase")
                        value: oobe.fdeConfirm
                        isSecret: true
                        revealSecret: win.showFdePassword
                        active: win.activeField === "fdeConfirm"
                        hasError: oobe.fdeError.length > 0 && oobe.fdeConfirm.length > 0
                        fieldId: "fdeConfirm"
                        onToggleReveal: win.showFdePassword = !win.showFdePassword
                    }

                    Text {
                        visible: oobe.enableFde && oobe.fdeError.length > 0
                        Layout.fillWidth: true
                        text: oobe.fdeError
                        color: "#FCA5A5"
                        font.pixelSize: 12
                        wrapMode: Text.WordWrap
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.topMargin: 6
                        spacing: 10

                        SecondaryButton {
                            Layout.preferredWidth: 110
                            Layout.fillWidth: false
                            text: win.t("上一步", "上一步", "Back")
                            onClicked: {
                                win.closeKeyboard()
                                win.step = 1
                            }
                        }

                        PrimaryButton {
                            enabledBtn: oobe.fdeValid
                            text: oobe.enableFde
                                ? win.t("下一步", "下一步", "Continue")
                                : win.t("跳过并继续", "略過並繼續", "Skip & Continue")
                            onClicked: {
                                win.closeKeyboard()
                                win.step = 3
                            }
                        }
                    }
                }

                // =========================================================
                // STEP 3: Preferences & Summary
                // =========================================================
                ColumnLayout {
                    visible: win.step === 3
                    Layout.fillWidth: true
                    spacing: 14

                    Text {
                        Layout.fillWidth: true
                        text: win.t("偏好设置与确认", "偏好設定與確認", "Preferences & Confirm")
                        color: "#F8FAFC"
                        font.pixelSize: 23
                        font.weight: Font.Bold
                    }

                    Text {
                        Layout.fillWidth: true
                        text: win.t(
                            "系统根目录采用不可变只读架构，由在线 A/B OTA 统一维护更新。",
                            "系統根目錄採用不可變唯讀架構，由線上 A/B OTA 統一維護更新。",
                            "The OS uses an immutable read-only rootfs maintained via atomic A/B OTA updates."
                        )
                        color: "#94A3B8"
                        font.pixelSize: 13
                        lineHeight: 1.4
                        wrapMode: Text.WordWrap
                    }

                    // Container China Mirror toggle
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: mirrorRow.implicitHeight + 28
                        radius: 16
                        color: oobe.containerChinaMirror ? "#123047" : "#0E1C2E"
                        border.width: 1
                        border.color: oobe.containerChinaMirror ? "#22D3EE" : "#1F344E"

                        RowLayout {
                            id: mirrorRow
                            anchors.fill: parent
                            anchors.margins: 14
                            spacing: 12

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 3

                                Text {
                                    text: win.t("容器内部启用国内镜像源", "容器內部啟用國內鏡像源", "Use China Mirror in App Container")
                                    color: "#F8FAFC"
                                    font.pixelSize: 15
                                    font.weight: Font.DemiBold
                                }

                                Text {
                                    Layout.fillWidth: true
                                    wrapMode: Text.WordWrap
                                    text: win.t(
                                        "为 Nura Tricks 应用容器配置清华大学 TUNA 软件源，国内下载更快（随时可在 Nura Tricks 中切换）",
                                        "為 Nura Tricks 應用容器設定清華大學 TUNA 軟體源（隨時可在 Nura Tricks 中切換）",
                                        "Configure Tsinghua TUNA Ubuntu APT mirror for Nura Tricks containers (toggleable anytime)"
                                    )
                                    color: "#94A3B8"
                                    font.pixelSize: 12
                                }
                            }

                            Rectangle {
                                width: 52
                                height: 30
                                radius: 15
                                color: oobe.containerChinaMirror ? "#06B6D4" : "#24374F"

                                Rectangle {
                                    width: 24
                                    height: 24
                                    radius: 12
                                    y: 3
                                    x: oobe.containerChinaMirror ? 25 : 3
                                    color: "#FFFFFF"
                                    Behavior on x { NumberAnimation { duration: 150 } }
                                }
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            onClicked: oobe.containerChinaMirror = !oobe.containerChinaMirror
                        }
                    }

                    // Summary card
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: summaryCol.implicitHeight + 28
                        radius: 16
                        color: "#0E1C2E"
                        border.width: 1
                        border.color: "#1F344E"

                        ColumnLayout {
                            id: summaryCol
                            anchors.fill: parent
                            anchors.margins: 14
                            spacing: 8

                            Text {
                                text: win.t("配置概览", "設定概覽", "Summary")
                                color: "#67E8F9"
                                font.pixelSize: 13
                                font.weight: Font.Bold
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                Text { text: win.t("系统语言", "系統語言", "Language"); color: "#94A3B8"; font.pixelSize: 13 }
                                Item { Layout.fillWidth: true }
                                Text {
                                    text: oobe.language === "zh_CN" ? "简体中文 (zh_CN)" : (oobe.language === "zh_TW" ? "繁體中文 (zh_TW)" : "English (en_US)")
                                    color: "#F8FAFC"; font.pixelSize: 13; font.weight: Font.Medium
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                Text { text: win.t("本地账户", "本機帳戶", "Account"); color: "#94A3B8"; font.pixelSize: 13 }
                                Item { Layout.fillWidth: true }
                                Text { text: oobe.username; color: "#F8FAFC"; font.pixelSize: 13; font.weight: Font.Medium }
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                Text { text: win.t("磁盘密码", "磁碟密碼", "Disk Unlock"); color: "#94A3B8"; font.pixelSize: 13 }
                                Item { Layout.fillWidth: true }
                                Text {
                                    text: oobe.enableFde
                                        ? win.t("已启用自定义密码", "已啟用自訂密碼", "Custom passphrase")
                                        : win.t("自动解锁", "自動解鎖", "Auto-unlock")
                                    color: "#F8FAFC"; font.pixelSize: 13; font.weight: Font.Medium
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                Text { text: win.t("系统 OTA", "系統 OTA", "System OTA"); color: "#94A3B8"; font.pixelSize: 13 }
                                Item { Layout.fillWidth: true }
                                Text { text: "cpday11-ota.hcgstudio.com"; color: "#34D399"; font.pixelSize: 13; font.weight: Font.Medium }
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.topMargin: 6
                        spacing: 10

                        SecondaryButton {
                            Layout.preferredWidth: 110
                            Layout.fillWidth: false
                            text: win.t("上一步", "上一步", "Back")
                            onClicked: win.step = 2
                        }

                        PrimaryButton {
                            text: win.t("完成并启动桌面", "完成並啟動桌面", "Finish Setup")
                            onClicked: {
                                win.step = 4
                                oobe.applyConfiguration()
                            }
                        }
                    }
                }

                // =========================================================
                // STEP 4: Applying / Done
                // =========================================================
                ColumnLayout {
                    visible: win.step === 4
                    Layout.fillWidth: true
                    spacing: 18

                    Item { Layout.preferredHeight: 34 }

                    Rectangle {
                        Layout.alignment: Qt.AlignHCenter
                        width: 88
                        height: 88
                        radius: 44
                        color: oobe.applyError.length > 0
                            ? "#3B1520"
                            : (oobe.applyDone ? "#0F3A33" : "#112840")
                        border.width: 2
                        border.color: oobe.applyError.length > 0
                            ? "#F87171"
                            : (oobe.applyDone ? "#34D399" : "#22D3EE")

                        Text {
                            visible: oobe.applyDone || oobe.applyError.length > 0
                            anchors.centerIn: parent
                            text: oobe.applyError.length > 0 ? "!" : "✓"
                            color: oobe.applyError.length > 0 ? "#FCA5A5" : "#34D399"
                            font.pixelSize: 38
                            font.weight: Font.Bold
                        }

                        BusyIndicator {
                            visible: oobe.applying
                            running: oobe.applying
                            anchors.centerIn: parent
                            width: 44
                            height: 44
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        text: oobe.applyError.length > 0
                            ? win.t("配置遇到问题", "設定遇到問題", "Setup Failed")
                            : (oobe.applyDone
                                ? win.t("配置已完成", "設定已完成", "You're All Set!")
                                : win.t("正在完成初始化…", "正在完成初始化…", "Finishing Setup..."))
                        color: "#F8FAFC"
                        font.pixelSize: 24
                        font.weight: Font.Bold
                    }

                    Text {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.WordWrap
                        text: oobe.applyError.length > 0 ? oobe.applyError : oobe.applyStep
                        color: oobe.applyError.length > 0 ? "#FCA5A5" : "#94A3B8"
                        font.pixelSize: 14
                    }

                    // Progress bar
                    Rectangle {
                        visible: oobe.applying || oobe.applyDone
                        Layout.fillWidth: true
                        implicitHeight: 8
                        radius: 4
                        color: "#172940"
                        clip: true

                        Rectangle {
                            height: parent.height
                            width: parent.width * Math.max(0.05, Math.min(1.0, oobe.applyProgress))
                            radius: 4
                            color: oobe.applyDone ? "#34D399" : "#22D3EE"
                            Behavior on width { NumberAnimation { duration: 220 } }
                        }
                    }

                    PrimaryButton {
                        visible: oobe.applyDone
                        Layout.topMargin: 12
                        text: win.t("进入 Nura 桌面", "進入 Nura 桌面", "Start Using Nura")
                        onClicked: oobe.finishAndExit()
                    }

                    RowLayout {
                        visible: oobe.applyError.length > 0
                        Layout.fillWidth: true
                        Layout.topMargin: 12
                        spacing: 10

                        SecondaryButton {
                            text: win.t("返回修改", "返回修改", "Go Back")
                            onClicked: win.step = 1
                        }

                        PrimaryButton {
                            text: win.t("重试", "重試", "Retry")
                            onClicked: oobe.applyConfiguration()
                        }
                    }
                }
            }
        }

        // Built-in Touch Keyboard
        TouchKeyboard {
            id: touchKb
            Layout.fillWidth: true
            enterLabel: {
                if (win.activeField === "confirmPassword" || win.activeField === "fdeConfirm") {
                    return win.t("完成", "完成", "Done")
                }
                return win.t("下一项", "下一項", "Next")
            }
            onKeyPressed: function(ch) { win.appendChar(ch) }
            onBackspacePressed: win.deleteChar()
            onEnterPressed: win.handleEnterKey()
            onHideRequested: win.closeKeyboard()
        }

        // Bottom rounded-corner safe area padding
        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: touchKb.open ? 18 : 28
        }
    }
}
