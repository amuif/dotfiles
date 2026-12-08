import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import qs.components
import qs.services

// Top-bar screen recorder button (logic lives in services/ScreenRecorder.qml).
// Click the icon to start, click again to stop. While recording: blinking red dot + elapsed time.
// Hovering it opens a popout to choose with / without audio (see Bar.checkPopout).
Item {
    id: root

    readonly property bool recording: ScreenRecorder.recording

    implicitWidth: layout.implicitWidth + Tokens.padding.small * 2
    implicitHeight: icon.implicitHeight

    Component.onCompleted: console.info("RecordButton: loaded in bar")

    RowLayout {
        id: layout

        anchors.centerIn: parent
        spacing: 0

        // Main toggle: record icon, or red dot + timer while recording
        Item {
            Layout.alignment: Qt.AlignVCenter
            implicitWidth: mainRow.implicitWidth + Tokens.padding.small * 2
            implicitHeight: icon.implicitHeight + Tokens.padding.small

            StateLayer {
                radius: Tokens.rounding.full
                onClicked: ScreenRecorder.toggle()
            }

            RowLayout {
                id: mainRow

                anchors.centerIn: parent
                spacing: Tokens.spacing.small

                MaterialIcon {
                    id: icon

                    Layout.alignment: Qt.AlignVCenter
                    visible: !root.recording
                    text: "screen_record"
                    color: Colours.palette.m3secondary
                    fontStyle: Tokens.font.icon.builders.small.weight(Font.Medium).build()
                }

                Rectangle {
                    Layout.alignment: Qt.AlignVCenter
                    visible: root.recording
                    implicitWidth: Math.round(icon.implicitHeight * 0.45)
                    implicitHeight: implicitWidth
                    radius: implicitWidth / 2
                    color: Colours.palette.m3error

                    SequentialAnimation on opacity {
                        running: root.recording
                        loops: Animation.Infinite
                        alwaysRunToEnd: true

                        NumberAnimation {
                            from: 1
                            to: 0.15
                            duration: 600
                            easing.type: Easing.InOutQuad
                        }
                        NumberAnimation {
                            from: 0.15
                            to: 1
                            duration: 600
                            easing.type: Easing.InOutQuad
                        }
                    }
                }

                StyledText {
                    Layout.alignment: Qt.AlignVCenter
                    visible: root.recording
                    text: {
                        const e = ScreenRecorder.elapsed;
                        const h = Math.floor(e / 3600);
                        const m = Math.floor((e % 3600) / 60);
                        const s = (e % 60).toString().padStart(2, "0");
                        return h > 0 ? `${h}:${m.toString().padStart(2, "0")}:${s}` : `${m}:${s}`;
                    }
                    font: Tokens.font.body.builders.small.scale(1.1).weight(Font.DemiBold).build()
                    color: Colours.palette.m3error
                }
            }
        }
    }
}
