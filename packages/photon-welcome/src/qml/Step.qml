// One Welcome step: a Hero at the top and the step's content below, scrolling
// when it does not fit. nextText and laterText label the bottom buttons.
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.photon.ui as P

QQC2.ScrollView {
    id: step
    property string title
    property string subtitle
    property string nextText: qsTr("Continue")
    property string laterText: ""
    property alias trailing: hero.trailing
    default property alias content: body.data
    readonly property bool shown: StackLayout.isCurrentItem

    contentWidth: availableWidth
    clip: true

    ColumnLayout {
        width: step.availableWidth
        spacing: 16
        Item { Layout.preferredHeight: 16 }
        P.Hero {
            id: hero
            title: step.title
            subtitle: step.subtitle
            Layout.leftMargin: 32
            Layout.rightMargin: 32
            Layout.fillWidth: true
        }
        ColumnLayout {
            id: body
            spacing: 16
            Layout.leftMargin: 32
            Layout.rightMargin: 32
            Layout.fillWidth: true
        }
        Item { Layout.preferredHeight: 24 }
    }
}
