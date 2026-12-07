import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import com.vms.sentinel
import "../theme"
import "../components"

Item {
    id: root

    required property var authController
    required property var statusController

    property bool showForgotInfo: false

    readonly property bool isDesktop: width >= VmsTheme.desktopBreakpoint
    readonly property bool isSmallUp: width >= VmsTheme.smallBreakpoint

    Component.onCompleted: usernameField.focusInput()

    function performSubmit() {
        authController.submit_login(
            usernameField.text,
            passwordField.text,
            rememberCheckbox.checked
        )
    }

    RowLayout {
        anchors.fill: parent
        spacing: 0

        // Left Operational Status Panel (5/12 cols on desktop)
        OperationalStatusPanel {
            visible: root.isDesktop
            Layout.fillHeight: true
            Layout.preferredWidth: Math.round(root.width * 5 / 12)
            statusController: root.statusController
        }

        // Right Authentication Area (7/12 cols on desktop, full on mobile)
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            color: VmsTheme.appBackground

            ScrollView {
                id: scrollArea
                anchors.fill: parent
                contentWidth: availableWidth
                clip: true

                Item {
                    width: scrollArea.availableWidth
                    height: Math.max(scrollArea.availableHeight,
                                     authCard.implicitHeight + footerText.implicitHeight + 64)

                    ColumnLayout {
                        id: rightColumn
                        anchors.fill: parent
                        anchors.leftMargin: root.isSmallUp ? VmsTheme.space3xl : VmsTheme.spaceLg
                        anchors.rightMargin: root.isSmallUp ? VmsTheme.space3xl : VmsTheme.spaceLg
                        anchors.topMargin: VmsTheme.space2xl
                        anchors.bottomMargin: VmsTheme.space2xl
                        spacing: 0

                        Item { Layout.fillHeight: true }

                        // Main Auth Card (max-w-md = 448px)
                        Rectangle {
                            id: authCard
                            Layout.alignment: Qt.AlignHCenter
                            Layout.fillWidth: true
                            Layout.maximumWidth: 448
                            radius: VmsTheme.radiusMd
                            color: VmsTheme.cardSurface
                            border.width: 1
                            border.color: VmsTheme.borderSubtle
                            implicitHeight: cardColumn.implicitHeight + (cardMargin * 2)

                            readonly property int cardMargin: root.isSmallUp ? VmsTheme.space3xl : VmsTheme.space2xl

                            ColumnLayout {
                                id: cardColumn
                                anchors.fill: parent
                                anchors.margins: parent.cardMargin
                                spacing: VmsTheme.spaceXl

                                // Brand Header (mobile icon + form heading)
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: VmsTheme.spaceMd

                                    VmsBrandMark {
                                        visible: !root.isDesktop
                                        darkSurface: false
                                        compact: true
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: VmsTheme.spaceBase

                                        Text {
                                            Layout.fillWidth: true
                                            text: "Masuk ke Sistem"
                                            font.family: VmsTheme.fontSans
                                            font.pixelSize: VmsTheme.textHeadlineLg
                                            font.weight: Font.Bold
                                            color: VmsTheme.textPrimary
                                        }

                                        Text {
                                            Layout.fillWidth: true
                                            wrapMode: Text.WordWrap
                                            text: "Gunakan akun operator atau administrator terdaftar untuk mengakses pemantauan kamera."
                                            font.family: VmsTheme.fontSans
                                            font.pixelSize: VmsTheme.textBodySm
                                            font.weight: Font.Medium
                                            color: VmsTheme.textSecondary
                                            lineHeight: 1.38
                                        }
                                    }
                                }

                                // Conditional Session / Logout Notice Banner
                                VmsAlertBanner {
                                    Layout.fillWidth: true
                                    variant: "warning"
                                    message: root.authController.session_notice_message
                                }

                                // Invalid Credentials / Locked Account Alert Banner
                                VmsAlertBanner {
                                    Layout.fillWidth: true
                                    variant: "danger"
                                    message: root.authController.auth_error_message
                                }

                                // Login Form
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: VmsTheme.spaceLg

                                    VmsTextField {
                                        id: usernameField
                                        Layout.fillWidth: true
                                        label: "Username atau Email"
                                        placeholderText: "admin@vms.internal"
                                        autoFocus: true
                                        errorText: root.authController.username_error
                                        enabled: !root.authController.is_loading && !root.authController.is_locked
                                        onTextEditedByUser: root.authController.clear_username_error()
                                        onSubmitted: root.performSubmit()
                                    }

                                    VmsTextField {
                                        id: passwordField
                                        Layout.fillWidth: true
                                        label: "Kata Sandi"
                                        placeholderText: "Masukkan kata sandi"
                                        isPassword: true
                                        errorText: root.authController.password_error
                                        enabled: !root.authController.is_loading && !root.authController.is_locked
                                        onTextEditedByUser: root.authController.clear_password_error()
                                        onSubmitted: root.performSubmit()
                                    }

                                    // Utility Row (Remember Me + Forgot Password)
                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: VmsTheme.spaceSm

                                        CheckBox {
                                            id: rememberCheckbox
                                            text: "Ingat sesi saya di perangkat ini"
                                            enabled: !root.authController.is_loading && !root.authController.is_locked
                                            padding: 0
                                            spacing: VmsTheme.spaceSm

                                            HoverHandler {
                                                cursorShape: rememberCheckbox.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                            }

                                            indicator: Rectangle {
                                                implicitWidth: 16
                                                implicitHeight: 16
                                                x: rememberCheckbox.leftPadding
                                                y: parent.height / 2 - height / 2
                                                radius: VmsTheme.radiusXs
                                                color: rememberCheckbox.checked ? VmsTheme.primary : VmsTheme.inputSurface
                                                border.width: 1
                                                border.color: rememberCheckbox.checked
                                                    ? VmsTheme.primary
                                                    : (rememberCheckbox.hovered ? VmsTheme.borderControlHover : VmsTheme.borderControl)

                                                VmsIcon {
                                                    anchors.centerIn: parent
                                                    visible: rememberCheckbox.checked
                                                    name: "check"
                                                    size: 12
                                                    color: VmsTheme.textOnPrimary
                                                }
                                            }

                                            contentItem: Text {
                                                text: rememberCheckbox.text
                                                font.family: VmsTheme.fontSans
                                                font.pixelSize: VmsTheme.textLabelSm
                                                font.weight: Font.Medium
                                                color: rememberCheckbox.enabled ? VmsTheme.textSecondary : VmsTheme.textMuted
                                                verticalAlignment: Text.AlignVCenter
                                                leftPadding: rememberCheckbox.indicator.width + rememberCheckbox.spacing
                                            }
                                        }

                                        Item { Layout.fillWidth: true }

                                        MouseArea {
                                            id: forgotBtn
                                            implicitWidth: forgotText.implicitWidth
                                            implicitHeight: forgotText.implicitHeight
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: root.showForgotInfo = !root.showForgotInfo

                                            Text {
                                                id: forgotText
                                                text: "Lupa kata sandi?"
                                                font.family: VmsTheme.fontSans
                                                font.pixelSize: VmsTheme.textLabelSm
                                                font.weight: Font.Medium
                                                color: forgotBtn.containsMouse ? VmsTheme.primaryHover : VmsTheme.primary
                                            }
                                        }
                                    }

                                    VmsPrimaryButton {
                                        Layout.fillWidth: true
                                        text: root.authController.submit_button_label
                                        loading: root.authController.is_loading
                                        enabled: !root.authController.is_loading && !root.authController.is_locked
                                        onClicked: root.performSubmit()
                                    }
                                }

                                // Forgot Password Inline Info Box
                                VmsAlertBanner {
                                    Layout.fillWidth: true
                                    variant: "info"
                                    closable: true
                                    message: root.showForgotInfo
                                        ? "Pemulihan kata sandi dikelola oleh Administrator sistem. Hubungi IT/Admin untuk reset akses akun Anda."
                                        : ""
                                    onClosed: root.showForgotInfo = false
                                }
                            }
                        }

                        Item { Layout.fillHeight: true }

                        // Compact Footer
                        Text {
                            id: footerText
                            Layout.fillWidth: true
                            Layout.topMargin: VmsTheme.spaceLg
                            horizontalAlignment: Text.AlignHCenter
                            wrapMode: Text.WordWrap
                            text: root.statusController.footer_prefix_label + " " + root.statusController.server_clock_text + " WIB"
                            font.family: VmsTheme.fontMono
                            font.pixelSize: VmsTheme.textMonoSm
                            font.weight: Font.Medium
                            color: VmsTheme.textSecondary
                        }
                    }
                }
            }
        }
    }
}
