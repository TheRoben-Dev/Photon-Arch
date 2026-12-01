// Control Center sidebar: search, the overview, then Photon's sections with
// their pages. `cc` is the window (catalog, current, open()).
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.photon.ui as P

Rectangle {
    id: root
    color: P.Tokens.bg_1

    property string query: search.text.trim().toLowerCase()

    function matches(page) {
        if (query.length === 0) return true
        return (page.name + " " + page.description + " " + page.keywords).toLowerCase().indexOf(query) >= 0
    }
    // Sections with the pages that match the search; empty sections hidden while searching.
    readonly property var shown: {
        const out = []
        for (const s of cc.catalog) {
            if (s.id === "overview") continue
            const pages = s.pages.filter(matches)
            if (pages.length > 0) out.push({ id: s.id, title: s.title, icon: s.icon, pages: pages })
        }
        return out
    }

    Rectangle { // right edge
        anchors { top: parent.top; bottom: parent.bottom; right: parent.right }
        width: 1
        color: P.Tokens.line
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.rightMargin: 1
        spacing: 0

        // Title
        ColumnLayout {
            Layout.fillWidth: true
            Layout.margins: 18
            Layout.bottomMargin: 10
            spacing: 2
            Text {
                text: qsTr("Control Center")
                color: P.Tokens.text_0
                font.family: P.Tokens.fontDisplay
                font.weight: Font.Bold
                font.pixelSize: 22
                font.letterSpacing: 22 * 0.08
                font.capitalization: Font.AllUppercase
            }
            Text {
                text: "// PHOTON.ORCHESTRATOR"
                color: P.Tokens.primary
                font.family: P.Tokens.fontMono
                font.pixelSize: P.Tokens.fsXs
                font.letterSpacing: 1
            }
        }

        // Search
        Item {
            Layout.fillWidth: true
            Layout.leftMargin: 14
            Layout.rightMargin: 14
            Layout.bottomMargin: 10
            implicitHeight: 34
            P.Chamfer {
                anchors.fill: parent
                cut: P.Tokens.chamferSm
                fillColor: P.Tokens.bg_0
                strokeColor: search.activeFocus ? P.Tokens.primary : P.Tokens.line
            }
            TextInput {
                id: search
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 12
                verticalAlignment: TextInput.AlignVCenter
                color: P.Tokens.text_0
                selectionColor: P.Tokens.primary
                selectedTextColor: P.Tokens.on_accent
                font.pixelSize: P.Tokens.fsMd
                clip: true
                Keys.onReturnPressed: if (root.shown.length > 0) cc.open(root.shown[0].pages[0].id)
                Keys.onEscapePressed: text = ""
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: search.text.length === 0
                    text: qsTr("Search settings")
                    color: P.Tokens.text_1
                    font.pixelSize: P.Tokens.fsMd
                }
            }
        }

        QQC2.ScrollView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            QQC2.ScrollBar.horizontal.policy: QQC2.ScrollBar.AlwaysOff

            ColumnLayout {
                width: root.width - 1
                spacing: 0

                NavItem {
                    visible: root.query.length === 0
                    text: qsTr("Overview")
                    icon: "view-grid"
                    selected: cc.current === "overview"
                    onClicked: cc.open("overview")
                }

                Repeater {
                    model: root.shown
                    delegate: ColumnLayout {
                        id: sectionCol
                        required property var modelData
                        Layout.fillWidth: true
                        spacing: 0
                        P.SectionLabel {
                            Layout.fillWidth: true
                            Layout.leftMargin: 18
                            Layout.topMargin: 14
                            Layout.bottomMargin: 4
                            text: "// " + sectionCol.modelData.title
                            color: cc.currentSection === sectionCol.modelData.id ? P.Tokens.primary : P.Tokens.text_1
                        }
                        Repeater {
                            model: sectionCol.modelData.pages
                            delegate: NavItem {
                                required property var modelData
                                text: modelData.name
                                icon: modelData.icon
                                photon: modelData.photon
                                selected: cc.current === modelData.id
                                onClicked: cc.open(modelData.id)
                            }
                        }
                    }
                }

                Text {
                    visible: root.query.length > 0 && root.shown.length === 0
                    Layout.margins: 18
                    text: qsTr("Nothing matches \"%1\".").arg(search.text)
                    color: P.Tokens.text_1
                    font.pixelSize: P.Tokens.fsMd
                }
                Item { Layout.preferredHeight: 16 }
            }
        }
    }

    component NavItem: Item {
        id: item
        property string text
        property string icon
        property bool selected: false
        property bool photon: false
        signal clicked()
        Layout.fillWidth: true
        implicitHeight: 34

        Rectangle {
            anchors.fill: parent
            anchors.leftMargin: 8
            anchors.rightMargin: 8
            color: item.selected ? Qt.rgba(P.Tokens.primary.r, P.Tokens.primary.g, P.Tokens.primary.b, 0.12)
                                 : (mouse.containsMouse ? P.Tokens.bg_2 : "transparent")
        }
        Rectangle { // selection bar
            visible: item.selected
            x: 8; width: 2; height: parent.height
            color: P.Tokens.primary
        }
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 20
            anchors.rightMargin: 16
            spacing: 10
            Image {
                source: item.icon.length > 0 ? "image://icon/" + item.icon : ""
                sourceSize.width: 18
                sourceSize.height: 18
                Layout.preferredWidth: 18
                Layout.preferredHeight: 18
                visible: status === Image.Ready
            }
            Text {
                text: item.text
                Layout.fillWidth: true
                elide: Text.ElideRight
                color: item.selected ? P.Tokens.text_0 : (item.photon ? P.Tokens.text_0 : P.Tokens.text_1)
                font.pixelSize: P.Tokens.fsMd + 1
            }
        }
        MouseArea {
            id: mouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: item.clicked()
        }
    }
}
