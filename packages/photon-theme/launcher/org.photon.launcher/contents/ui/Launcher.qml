/*
    SPDX-FileCopyrightText: 2026 Photon Orchestrator
    SPDX-License-Identifier: GPL-2.0-or-later
*/
// The launcher's window: header with the user and the search field, a rail of
// pages and categories, the page, and a footer with Game Mode and power.
// Everything Plasma-specific lives in main.qml and reaches this file through
// `backend`, so the same file can be drawn outside Plasma for a review.
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import "tokens.js" as Tokens

FocusScope {
    id: launcher

    // main.qml (or a review harness): models and actions.
    required property var backend

    readonly property real u: Kirigami.Units.gridUnit
    implicitWidth: Math.round(u * 50)
    implicitHeight: Math.round(u * 35)

    // Nightgrid's colours, from the theme's tokens: black, white and red.
    readonly property QtObject pal: QtObject {
        readonly property color bg: Tokens.c["bg-0"]
        readonly property color raised: Tokens.c["bg-1"]
        readonly property color lift: Tokens.c["bg-2"]
        readonly property color line: Tokens.c["line"]
        readonly property color edge: Tokens.mix(Tokens.c["line"], Tokens.c["text-1"], 0.45)
        readonly property color text: Tokens.c["text-0"]
        readonly property color dim: Tokens.c["text-1"]
        readonly property color red: Tokens.c["magenta"]
        readonly property string display: Tokens.fonts.display
        readonly property string mono: Tokens.fonts.mono
    }

    // What the right side shows: "pinned", "recent", or a category row.
    property string page: "pinned"
    property int categoryRow: -1
    readonly property bool searching: search.text.length > 0
    readonly property Item activeView: searching ? searchView
        : page === "pinned" ? pinnedGrid
        : page === "recent" ? recentList : categoryList

    function show(p, row) {
        page = p;
        categoryRow = row === undefined ? -1 : row;
        search.text = "";
    }
    function reset() {
        keyNav = false;
        search.text = "";
        show("pinned");
        search.forceActiveFocus();
    }
    function activateCurrent() {
        const v = activeView;
        if (!v || !v.model || v.count === 0) return;
        backend.activate(v.model, Math.max(0, v.currentIndex));
    }

    // --- Pieces -------------------------------------------------------------

    component Caps: Text {
        property QtObject pal
        color: pal.dim
        font.family: pal.display
        font.weight: Font.DemiBold
        font.pixelSize: Math.round(launcher.u * 0.72)
        font.letterSpacing: launcher.u * 0.12
        font.capitalization: Font.AllUppercase
        verticalAlignment: Text.AlignVCenter
    }

    // "// PINNED ───────── 08"
    component SectionHead: RowLayout {
        id: head
        property QtObject pal
        property string label
        property int count: -1
        spacing: launcher.u * 0.5
        Caps { pal: head.pal; text: "// " + head.label }
        Rectangle { Layout.fillWidth: true; height: 1; color: head.pal.line }
        Text {
            visible: head.count >= 0
            text: head.count < 10 ? "0" + head.count : head.count
            color: head.pal.dim
            font.family: head.pal.mono
            font.pixelSize: Math.round(launcher.u * 0.62)
        }
    }

    // A thin bar that shows where a list is scrolled to.
    component ScrollMark: Rectangle {
        id: mark
        property Flickable view
        property QtObject pal
        visible: view && view.visibleArea.heightRatio < 1
        width: 2
        x: view ? view.x + view.width - width - 3 : 0
        y: view ? view.y + view.visibleArea.yPosition * view.height : 0
        height: view ? Math.max(launcher.u, view.visibleArea.heightRatio * view.height) : 0
        color: pal.edge
    }

    // An icon button in the header and the footer; its name shows in the footer.
    component IconButton: Item {
        id: btn
        property QtObject pal
        property var icon
        property string label
        signal clicked()
        implicitWidth: launcher.u * 2
        implicitHeight: launcher.u * 2
        readonly property bool hot: area.containsMouse || activeFocus
        ChamferRect {
            anchors.fill: parent
            cut: launcher.u * 0.4
            fill: btn.hot ? btn.pal.lift : "transparent"
            stroke: btn.hot ? btn.pal.edge : "transparent"
        }
        Kirigami.Icon {
            anchors.centerIn: parent
            width: Kirigami.Units.iconSizes.smallMedium
            height: width
            source: btn.icon
            color: btn.hot ? btn.pal.text : btn.pal.dim
            isMask: true
        }
        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            onClicked: btn.clicked()
            onContainsMouseChanged: launcher.hint = containsMouse ? btn.label : ""
        }
        Accessible.role: Accessible.Button
        Accessible.name: label
    }

    // A rail entry: icon, name; the current one has the red bar.
    component RailButton: Item {
        id: rb
        property QtObject pal
        property var icon
        property string label
        property bool current
        property bool fresh
        signal clicked()
        implicitHeight: Math.round(launcher.u * 1.85)
        Layout.fillWidth: true
        readonly property bool hot: area.containsMouse
        Rectangle {
            anchors.fill: parent
            color: rb.current ? rb.pal.lift : rb.hot ? rb.pal.raised : "transparent"
        }
        Rectangle {
            visible: rb.current
            width: 3; height: parent.height
            color: rb.pal.red
        }
        Kirigami.Icon {
            id: ic
            x: launcher.u * 0.75
            anchors.verticalCenter: parent.verticalCenter
            width: Kirigami.Units.iconSizes.small
            height: width
            source: rb.icon
            color: rb.current || rb.hot ? rb.pal.text : rb.pal.dim
            isMask: true
        }
        Text {
            anchors.left: ic.right
            anchors.leftMargin: launcher.u * 0.6
            anchors.right: dot.left
            anchors.rightMargin: launcher.u * 0.3
            anchors.verticalCenter: parent.verticalCenter
            text: rb.label
            elide: Text.ElideRight
            color: rb.current || rb.hot ? rb.pal.text : rb.pal.dim
            font.family: rb.pal.display
            font.weight: Font.DemiBold
            font.pixelSize: Math.round(launcher.u * 0.86)
            font.letterSpacing: launcher.u * 0.06
            font.capitalization: Font.AllUppercase
        }
        // Newly installed apps inside.
        Rectangle {
            id: dot
            visible: rb.fresh
            width: 5; height: 5
            anchors.right: parent.right
            anchors.rightMargin: launcher.u * 0.6
            anchors.verticalCenter: parent.verticalCenter
            color: rb.pal.red
        }
        MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; onClicked: rb.clicked() }
        Accessible.role: Accessible.PageTab
        Accessible.name: label
    }

    // --- Layout -------------------------------------------------------------

    property string hint: ""
    // Set by the arrow keys: only then does the keyboard's item show.
    property bool keyNav: false

    Rectangle {
        anchors.fill: parent
        color: launcher.pal.bg
        opacity: 0.0   // the Plasma style draws the window; this is for a review harness
        objectName: "backdrop"
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        // Header: who is signed in, and two shortcuts.
        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: launcher.u * 0.25
            Layout.rightMargin: launcher.u * 0.25
            spacing: launcher.u * 0.7

            Item {
                id: avatar
                implicitWidth: Math.round(launcher.u * 2.4)
                implicitHeight: implicitWidth
                Image {
                    id: face
                    anchors.fill: parent
                    anchors.margins: 1
                    source: launcher.backend.avatar
                    sourceSize.width: width * 2
                    fillMode: Image.PreserveAspectCrop
                    visible: status === Image.Ready
                }
                Text {
                    anchors.centerIn: parent
                    visible: !face.visible
                    text: launcher.backend.userName.charAt(0).toUpperCase()
                    color: launcher.pal.text
                    font.family: launcher.pal.display
                    font.weight: Font.Bold
                    font.pixelSize: Math.round(launcher.u * 1.2)
                }
                // Cut the picture's corners to the frame.
                Canvas {
                    anchors.fill: parent
                    property color bg: launcher.pal.bg
                    onBgChanged: requestPaint()
                    onPaint: {
                        const g = getContext("2d"), c = launcher.u * 0.5;
                        g.clearRect(0, 0, width, height);
                        g.fillStyle = bg;
                        g.beginPath(); g.moveTo(0, 0); g.lineTo(c, 0); g.lineTo(0, c); g.closePath(); g.fill();
                        g.beginPath(); g.moveTo(width, height); g.lineTo(width - c, height); g.lineTo(width, height - c); g.closePath(); g.fill();
                    }
                }
                ChamferRect { anchors.fill: parent; cut: launcher.u * 0.5; stroke: launcher.pal.edge }
            }

            ColumnLayout {
                spacing: 0
                Text {
                    text: launcher.backend.userName
                    color: launcher.pal.text
                    font.family: launcher.pal.display
                    font.weight: Font.Bold
                    font.pixelSize: Math.round(launcher.u * 1.1)
                    font.letterSpacing: launcher.u * 0.1
                    font.capitalization: Font.AllUppercase
                }
                Text {
                    text: launcher.backend.userLine
                    color: launcher.pal.dim
                    font.family: launcher.pal.mono
                    font.pixelSize: Math.round(launcher.u * 0.62)
                }
            }

            Item { Layout.fillWidth: true }

            IconButton {
                pal: launcher.pal; icon: "photon-launcher-home"; label: "Home folder"
                onClicked: launcher.backend.run("home")
            }
            IconButton {
                pal: launcher.pal; icon: "org.photon.ControlCenter"; label: "Control Center"
                onClicked: launcher.backend.run("controlcenter")
            }
        }

        // Search: always has the keyboard, so typing anywhere searches.
        Item {
            Layout.fillWidth: true
            Layout.topMargin: launcher.u * 0.8
            Layout.leftMargin: launcher.u * 0.25
            Layout.rightMargin: launcher.u * 0.25
            implicitHeight: Math.round(launcher.u * 2.3)

            ChamferRect {
                anchors.fill: parent
                cut: launcher.u * 0.55
                fill: launcher.pal.raised
                stroke: search.activeFocus ? Qt.alpha(launcher.pal.text, 0.55) : launcher.pal.line
            }
            Rectangle {   // the caret's red tick, on the left edge
                x: 0; width: 3
                y: launcher.u * 0.55; height: parent.height - launcher.u * 0.55
                color: launcher.pal.red
                visible: search.activeFocus
            }
            Kirigami.Icon {
                id: glass
                x: launcher.u * 0.8
                anchors.verticalCenter: parent.verticalCenter
                width: Kirigami.Units.iconSizes.small; height: width
                source: "photon-launcher-search"
                color: launcher.pal.dim
                isMask: true
            }
            TextInput {
                id: search
                objectName: "search"
                anchors.left: glass.right
                anchors.leftMargin: launcher.u * 0.6
                anchors.right: keyhint.left
                anchors.rightMargin: launcher.u * 0.5
                anchors.verticalCenter: parent.verticalCenter
                focus: true
                color: launcher.pal.text
                selectionColor: launcher.pal.edge
                selectedTextColor: launcher.pal.text
                font.pixelSize: Math.round(launcher.u * 0.85)
                clip: true
                onTextChanged: launcher.backend.query(text)
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: search.text.length === 0
                    text: "Search apps, files and settings"
                    color: launcher.pal.dim
                    font: search.font
                }
                Keys.onPressed: event => {
                    const v = launcher.activeView;
                    const grid = v === launcher.pinnedGridView;
                    if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                        launcher.activateCurrent();
                    } else if (event.key === Qt.Key_Escape) {
                        if (search.text.length) search.text = ""; else launcher.backend.close();
                    } else if (event.key === Qt.Key_Down && v) {
                        if (grid) v.moveCurrentIndexDown(); else v.incrementCurrentIndex();
                    } else if (event.key === Qt.Key_Up && v) {
                        if (grid) v.moveCurrentIndexUp(); else v.decrementCurrentIndex();
                    } else if (grid && event.key === Qt.Key_Right && search.text.length === 0) {
                        v.moveCurrentIndexRight();
                    } else if (grid && event.key === Qt.Key_Left && search.text.length === 0) {
                        v.moveCurrentIndexLeft();
                    } else if (event.key === Qt.Key_Menu && v && v.currentItem) {
                        v.currentItem.menu();
                    } else {
                        return;
                    }
                    if (event.key !== Qt.Key_Return && event.key !== Qt.Key_Enter && event.key !== Qt.Key_Escape)
                        launcher.keyNav = true;
                    event.accepted = true;
                }
            }
            Text {
                id: keyhint
                anchors.right: parent.right
                anchors.rightMargin: launcher.u * 0.8
                anchors.verticalCenter: parent.verticalCenter
                text: launcher.searching ? "ENTER TO OPEN" : "TYPE TO SEARCH"
                color: Qt.alpha(launcher.pal.dim, 0.7)
                font.family: launcher.pal.mono
                font.pixelSize: Math.round(launcher.u * 0.55)
            }
        }

        // Rail and page.
        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.topMargin: launcher.u * 0.8
            spacing: 0

            Flickable {
                id: rail
                Layout.preferredWidth: Math.round(launcher.u * 11)
                Layout.fillHeight: true
                contentHeight: railColumn.implicitHeight
                boundsBehavior: Flickable.StopAtBounds
                clip: true

                ColumnLayout {
                    id: railColumn
                    width: rail.width
                    spacing: 1
                    RailButton {
                        pal: launcher.pal; icon: "photon-launcher-pinned"; label: "Pinned"
                        current: !launcher.searching && launcher.page === "pinned"
                        onClicked: launcher.show("pinned")
                    }
                    RailButton {
                        pal: launcher.pal; icon: "photon-launcher-recent"; label: "Recent"
                        current: !launcher.searching && launcher.page === "recent"
                        onClicked: launcher.show("recent")
                    }
                    RailButton {
                        pal: launcher.pal; icon: "photon-launcher-all"; label: "All apps"
                        current: !launcher.searching && launcher.page === "category" && launcher.categoryRow === 0
                        onClicked: launcher.show("category", 0)
                    }
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.topMargin: launcher.u * 0.45
                        Layout.bottomMargin: launcher.u * 0.45
                        Layout.leftMargin: launcher.u * 0.75
                        Layout.rightMargin: launcher.u * 0.75
                        height: 1
                        color: launcher.pal.line
                    }
                    Repeater {
                        model: launcher.backend.categories
                        delegate: RailButton {
                            required property int index
                            required property var model
                            pal: launcher.pal
                            visible: index > 0 && !model.isSeparator
                            icon: model.decoration
                            // KDE calls apps without a category "Lost & Found".
                            label: model.display === "Lost & Found" ? "Other" : model.display
                            fresh: !!model.isNewlyInstalled
                            current: !launcher.searching && launcher.page === "category" && launcher.categoryRow === index
                            onClicked: launcher.show("category", index)
                        }
                    }
                }
            }
            ScrollMark { view: rail; pal: launcher.pal }

            Rectangle { Layout.fillHeight: true; width: 1; color: launcher.pal.line }

            Item {
                id: pageArea
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.leftMargin: launcher.u * 0.9
                Layout.rightMargin: launcher.u * 0.25
                clip: true

                // Pinned, with what was used last under it.
                Flickable {
                    id: pinnedPage
                    anchors.fill: parent
                    visible: !launcher.searching && launcher.page === "pinned"
                    contentHeight: pinnedColumn.implicitHeight
                    boundsBehavior: Flickable.StopAtBounds

                    ColumnLayout {
                        id: pinnedColumn
                        width: pinnedPage.width - launcher.u * 0.5
                        spacing: launcher.u * 0.5

                        SectionHead { pal: launcher.pal; label: "Pinned"; count: launcher.backend.favorites.count; Layout.fillWidth: true }

                        GridView {
                            id: pinnedGrid
                            Layout.fillWidth: true
                            readonly property int columns: Math.max(1, Math.floor(width / (launcher.u * 6.2)))
                            cellWidth: Math.floor(width / columns)
                            cellHeight: Math.round(launcher.u * 5.6)
                            implicitHeight: Math.ceil(count / columns) * cellHeight
                            interactive: false
                            model: launcher.backend.favorites
                            currentIndex: 0
                            highlightFollowsCurrentItem: false
                            keyNavigationEnabled: true
                            delegate: Tile {}
                        }
                        Text {
                            visible: launcher.backend.favorites.count === 0
                            text: "Right-click any app and choose Pin to keep it here."
                            color: launcher.pal.dim
                            font.pixelSize: Math.round(launcher.u * 0.75)
                        }

                        SectionHead {
                            visible: launcher.backend.showRecent && recentGrid.count > 0
                            pal: launcher.pal; label: "Recent"; Layout.fillWidth: true
                            Layout.topMargin: launcher.u * 0.6
                        }
                        GridView {
                            id: recentGrid
                            visible: launcher.backend.showRecent && count > 0
                            Layout.fillWidth: true
                            cellWidth: Math.floor(width / 2)
                            cellHeight: Math.round(launcher.u * 2.6)
                            implicitHeight: Math.ceil(Math.min(count, 6) / 2) * cellHeight
                            interactive: false
                            clip: true
                            model: launcher.backend.recent
                            currentIndex: -1
                            delegate: Row_ { compact: true; width: recentGrid.cellWidth - launcher.u * 0.3 }
                        }
                    }
                }
                ScrollMark { view: pinnedPage; pal: launcher.pal }

                // Recently used apps and files.
                ListView {
                    id: recentList
                    anchors.fill: parent
                    anchors.rightMargin: launcher.u * 0.5
                    visible: !launcher.searching && launcher.page === "recent"
                    model: visible ? launcher.backend.recent : null
                    boundsBehavior: Flickable.StopAtBounds
                    header: SectionHead { pal: launcher.pal; label: "Recent"; width: recentList.width; height: launcher.u * 1.6 }
                    delegate: Row_ { width: recentList.width }
                    highlightMoveDuration: 0
                }
                ScrollMark { view: recentList; pal: launcher.pal }

                // A category, or every app A to Z.
                ListView {
                    id: categoryList
                    anchors.fill: parent
                    anchors.rightMargin: launcher.u * 0.5
                    visible: !launcher.searching && launcher.page === "category"
                    model: visible ? launcher.backend.categoryModel(launcher.categoryRow) : null
                    boundsBehavior: Flickable.StopAtBounds
                    highlightMoveDuration: 0
                    delegate: Row_ { width: categoryList.width }
                    section.property: launcher.categoryRow === 0 ? "group" : ""   // the first letter, from the apps model
                    section.criteria: ViewSection.FirstCharacter
                    section.delegate: Item {
                        id: letter
                        required property string section
                        width: categoryList.width
                        height: launcher.u * 1.4
                        SectionHead {
                            anchors.fill: parent; anchors.topMargin: launcher.u * 0.25
                            pal: launcher.pal; label: letter.section.toUpperCase()
                        }
                    }
                }
                ScrollMark { view: categoryList; pal: launcher.pal }

                // Search results, grouped by where they come from.
                ListView {
                    id: searchView
                    anchors.fill: parent
                    anchors.rightMargin: launcher.u * 0.5
                    visible: launcher.searching
                    model: launcher.backend.results
                    boundsBehavior: Flickable.StopAtBounds
                    highlightMoveDuration: 0
                    currentIndex: 0
                    onCountChanged: currentIndex = 0
                    delegate: Row_ { width: searchView.width }
                    section.property: "group"
                    section.delegate: Item {
                        id: group
                        required property string section
                        width: searchView.width
                        height: launcher.u * 1.7
                        SectionHead {
                            anchors.fill: parent; anchors.topMargin: launcher.u * 0.4
                            pal: launcher.pal; label: group.section
                        }
                    }
                    Text {
                        anchors.centerIn: parent
                        visible: searchView.count === 0 && !launcher.backend.querying
                        text: "Nothing found for “" + search.text + "”"
                        color: launcher.pal.dim
                        font.pixelSize: Math.round(launcher.u * 0.8)
                    }
                }
                ScrollMark { view: searchView; pal: launcher.pal }
            }
        }

        // Footer: Game Mode on the left, the session on the right.
        Rectangle {
            Layout.fillWidth: true
            Layout.topMargin: launcher.u * 0.6
            height: 1
            color: launcher.pal.line
        }
        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: launcher.u * 0.6
            Layout.leftMargin: launcher.u * 0.25
            Layout.rightMargin: launcher.u * 0.25
            spacing: launcher.u * 0.3

            Item {
                id: gameMode
                implicitWidth: gmRow.implicitWidth + launcher.u * 1.6
                implicitHeight: Math.round(launcher.u * 2)
                readonly property bool hot: gmArea.containsMouse
                ChamferRect {
                    anchors.fill: parent
                    cut: launcher.u * 0.45
                    fill: gameMode.hot ? launcher.pal.lift : launcher.pal.raised
                    stroke: gameMode.hot ? Qt.alpha(launcher.pal.text, 0.55) : launcher.pal.edge
                }
                Row {
                    id: gmRow
                    anchors.centerIn: parent
                    spacing: launcher.u * 0.5
                    Kirigami.Icon {
                        anchors.verticalCenter: parent.verticalCenter
                        width: Kirigami.Units.iconSizes.small; height: width
                        source: "photon-launcher-gamemode"
                        color: launcher.pal.text
                        isMask: true
                    }
                    Caps {
                        pal: launcher.pal
                        text: "Game Mode"
                        color: launcher.pal.text
                        font.pixelSize: Math.round(launcher.u * 0.8)
                    }
                }
                MouseArea {
                    id: gmArea
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: launcher.backend.run("gamemode")
                    onContainsMouseChanged: launcher.hint = containsMouse ? "Leave the desktop for Steam's full-screen session" : ""
                }
                Accessible.role: Accessible.Button
                Accessible.name: "Game Mode"
            }

            Text {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignRight
                text: launcher.hint.toUpperCase()
                elide: Text.ElideLeft
                color: launcher.pal.dim
                font.family: launcher.pal.mono
                font.pixelSize: Math.round(launcher.u * 0.6)
            }

            IconButton { pal: launcher.pal; icon: "system-lock-screen"; label: "Lock"; onClicked: launcher.backend.session("lock-screen") }
            IconButton { pal: launcher.pal; icon: "system-log-out"; label: "Log out"; onClicked: launcher.backend.session("logout") }
            IconButton { pal: launcher.pal; icon: "system-suspend"; label: "Sleep"; onClicked: launcher.backend.session("suspend") }
            IconButton { pal: launcher.pal; icon: "system-reboot"; label: "Restart"; onClicked: launcher.backend.session("reboot") }

            // Shut down: the one control that ends the session gets the red tick.
            Item {
                id: shutdown
                implicitWidth: sdRow.implicitWidth + launcher.u * 1.6
                implicitHeight: Math.round(launcher.u * 2)
                readonly property bool hot: sdArea.containsMouse
                ChamferRect {
                    anchors.fill: parent
                    cut: launcher.u * 0.45
                    fill: shutdown.hot ? launcher.pal.lift : "transparent"
                    stroke: shutdown.hot ? Qt.alpha(launcher.pal.text, 0.55) : launcher.pal.edge
                }
                Shape_tick { anchors.fill: parent; cut: launcher.u * 0.45; color: launcher.pal.red }
                Row {
                    id: sdRow
                    anchors.centerIn: parent
                    spacing: launcher.u * 0.5
                    Kirigami.Icon {
                        anchors.verticalCenter: parent.verticalCenter
                        width: Kirigami.Units.iconSizes.small; height: width
                        source: "system-shutdown"
                        color: launcher.pal.text
                        isMask: true
                    }
                    Caps { pal: launcher.pal; text: "Shut down"; color: launcher.pal.text; font.pixelSize: Math.round(launcher.u * 0.8) }
                }
                MouseArea {
                    id: sdArea
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: launcher.backend.session("shutdown")
                }
                Accessible.role: Accessible.Button
                Accessible.name: "Shut down"
            }
        }
    }

    readonly property alias pinnedGridView: pinnedGrid

    // The red tick on the bottom right cut, as on Photon's icons.
    component Shape_tick: Canvas {
        property real cut: 8
        property color color
        onColorChanged: requestPaint()
        onPaint: {
            const g = getContext("2d"), w = width, h = height, c = cut;
            g.clearRect(0, 0, w, h);
            g.fillStyle = color;
            g.beginPath();
            g.moveTo(w, h - c); g.lineTo(w - c, h); g.lineTo(w - c - 4, h); g.lineTo(w, h - c - 4);
            g.closePath(); g.fill();
        }
    }

    // A pinned app: big icon, name under it.
    component Tile: Item {
        id: tile
        required property int index
        required property var model
        readonly property GridView view: GridView.view
        width: view.cellWidth
        height: view.cellHeight
        readonly property bool hot: area.containsMouse
        readonly property bool current: view.currentIndex === index && launcher.activeView === view && !area.containsMouse && launcher.keyNav
        function menu() { launcher.backend.openMenu(view.model, index, tile, width / 2, height / 2, true) }

        ChamferRect {
            anchors.fill: parent
            anchors.margins: launcher.u * 0.15
            cut: launcher.u * 0.5
            fill: tile.hot || tile.current ? launcher.pal.lift : "transparent"
            stroke: tile.current ? Qt.alpha(launcher.pal.text, 0.55) : tile.hot ? launcher.pal.edge : "transparent"
        }
        Kirigami.Icon {
            id: icon
            anchors.horizontalCenter: parent.horizontalCenter
            y: launcher.u * 0.75
            width: Kirigami.Units.iconSizes.large
            height: width
            source: tile.model.decoration
        }
        Rectangle {
            visible: !!tile.model.isNewlyInstalled
            width: 6; height: 6
            anchors.left: icon.right
            anchors.top: icon.top
            color: launcher.pal.red
        }
        Text {
            anchors.top: icon.bottom
            anchors.topMargin: launcher.u * 0.4
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: launcher.u * 0.3
            anchors.rightMargin: launcher.u * 0.3
            horizontalAlignment: Text.AlignHCenter
            text: tile.model.display
            wrapMode: Text.Wrap
            maximumLineCount: 2
            elide: Text.ElideRight
            color: tile.hot || tile.current ? launcher.pal.text : Qt.tint(launcher.pal.text, Qt.alpha(launcher.pal.dim, 0.35))
            font.pixelSize: Math.round(launcher.u * 0.74)
        }
        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: mouse => {
                if (mouse.button === Qt.RightButton)
                    launcher.backend.openMenu(tile.view.model, tile.index, tile, mouse.x, mouse.y, true);
                else
                    launcher.backend.activate(tile.view.model, tile.index);
            }
        }
        Accessible.role: Accessible.Button
        Accessible.name: model.display
    }

    // An app, file or search result in a list.
    component Row_: Item {
        id: row
        required property int index
        required property var model
        property bool compact: false
        readonly property ListView list: ListView.view
        readonly property GridView grid: GridView.view
        readonly property var view: list ? list : grid
        height: Math.round(launcher.u * (compact ? 2.4 : 2.5))
        readonly property bool hot: area.containsMouse
        readonly property bool current: !compact && view && view.currentIndex === index && launcher.activeView === view && !area.containsMouse
            && (launcher.searching || launcher.keyNav)
        function menu() { launcher.backend.openMenu(view.model, index, row, width / 2, height / 2, false) }

        Rectangle {
            anchors.fill: parent
            anchors.bottomMargin: 1
            color: row.hot || row.current ? launcher.pal.lift : "transparent"
        }
        Rectangle {
            visible: row.current
            width: 3; height: parent.height - 1
            color: launcher.pal.red
        }
        Kirigami.Icon {
            id: ricon
            x: launcher.u * 0.6
            anchors.verticalCenter: parent.verticalCenter
            width: row.compact ? Kirigami.Units.iconSizes.smallMedium : Kirigami.Units.iconSizes.medium
            height: width
            source: row.model.decoration
        }
        Text {
            id: name
            anchors.left: ricon.right
            anchors.leftMargin: launcher.u * 0.65
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: row.compact && desc.text ? -launcher.u * 0.38 : 0
            width: Math.min(implicitWidth, parent.width - x - (row.compact ? launcher.u * 0.5 : launcher.u * 8))
            text: row.model.display
            elide: Text.ElideRight
            color: launcher.pal.text
            font.pixelSize: Math.round(launcher.u * (row.compact ? 0.74 : 0.8))
        }
        Rectangle {
            visible: !!row.model.isNewlyInstalled
            width: 5; height: 5
            anchors.left: name.right; anchors.leftMargin: launcher.u * 0.4
            anchors.verticalCenter: name.verticalCenter
            color: launcher.pal.red
        }
        Text {
            id: desc
            text: row.model.description || ""
            elide: Text.ElideRight
            color: launcher.pal.dim
            font.pixelSize: Math.round(launcher.u * (row.compact ? 0.62 : 0.7))
            // In a list: right-aligned beside the name. Compact: under it.
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: row.compact ? launcher.u * 0.42 : 0
            x: row.compact ? name.x : Math.max(name.x + name.width + launcher.u, parent.width - width - launcher.u * 0.6)
            width: row.compact ? parent.width - name.x - launcher.u * 0.5
                               : Math.min(implicitWidth, parent.width - name.x - name.width - launcher.u * 1.6)
            horizontalAlignment: row.compact ? Text.AlignLeft : Text.AlignRight
        }
        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: mouse => {
                if (mouse.button === Qt.RightButton)
                    launcher.backend.openMenu(row.view.model, row.index, row, mouse.x, mouse.y, false);
                else
                    launcher.backend.activate(row.view.model, row.index);
            }
        }
        Accessible.role: Accessible.Button
        Accessible.name: model.display
    }
}
