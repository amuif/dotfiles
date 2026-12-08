pragma ComponentBehavior: Bound

// Screen recorder hover popout: choose whether recordings include desktop audio.
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Caelestia.Config
import qs.components
import qs.components.controls
import qs.services

Item {
    id: root

    required property PopoutState popouts

    implicitWidth: 220
    implicitHeight: layout.implicitHeight + Tokens.padding.medium * 2

    ButtonGroup {
        id: group
    }

    ColumnLayout {
        id: layout

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: Tokens.spacing.medium

        StyledText {
            text: qsTr("Screen recording")
            font: Tokens.font.body.builders.medium.weight(Font.Medium).build()
        }

        StyledRadioButton {
            Layout.fillWidth: true
            ButtonGroup.group: group
            checked: ScreenRecorder.withAudio
            text: qsTr("With audio")
            onClicked: ScreenRecorder.setAudio(true)
        }

        StyledRadioButton {
            Layout.fillWidth: true
            ButtonGroup.group: group
            checked: !ScreenRecorder.withAudio
            text: qsTr("Without audio")
            onClicked: ScreenRecorder.setAudio(false)
        }
    }
}
