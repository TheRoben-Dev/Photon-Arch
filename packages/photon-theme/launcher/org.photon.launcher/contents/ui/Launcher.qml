/*
    SPDX-FileCopyrightText: 2026 Photon Orchestrator
    SPDX-License-Identifier: GPL-2.0-or-later
*/
// The launcher's window, in the dossier style (Roben, 2026-12-02; mockup in
// theme-review/dossier/2-launcher): a numbered index down the left, pinned
// apps in a hairline grid with crosshairs, recent files on leader lines, the
// session in the footer. Everything Plasma-specific lives in main.qml and
// reaches this file through `backend`, so the same file can be drawn outside
// Plasma for a review.
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import QtQuick.Window
import org.kde.kirigami as Kirigami

FocusScope {
    id: launcher

    // main.qml (or a review harness): models and actions.
    required property var backend

    readonly property real u: Kirigami.Units.gridUnit
    // The mockup's sizes are in pixels at an 18 px grid unit.
    function px(n) { return Math.round(n * u / 18); }
    // The mockup's size, or less on a screen that can't fit it; everything
    // below follows the size the launcher actually gets.
    implicitWidth: Screen.desktopAvailableWidth > 0 ? Math.min(px(1120), Math.round(Screen.desktopAvailableWidth * 0.9)) : px(1120)
    implicitHeight: Screen.desktopAvailableHeight > 0 ? Math.min(px(800), Math.round(Screen.desktopAvailableHeight * 0.9)) : px(800)

    // The colours: the active Look's, else the dossier's (LookPalette.qml).
    // main.qml hands over the one it keeps current; drawn on its own (a review
    // harness), the launcher makes its own.
    readonly property QtObject pal: backend.lookPalette ? backend.lookPalette : ownPalette
    readonly property LookPalette ownPalette: LookPalette {}
    readonly property string uiFont: Qt.application.font.family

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
    function two(n) { return n < 10 ? "0" + n : String(n); }
    function greeting() {
        const h = new Date().getHours();
        return h < 5 ? "Good night." : h < 12 ? "Good morning." : h < 18 ? "Good afternoon." : "Good evening.";
    }
    // Where a recent file lives, the way Plasma names it ("Home/Projects"), as "~/PROJECTS".
    function place(desc) {
        const d = String(desc || "");
        if (d === "") return "";
        if (d.indexOf("Home") === 0) return "~" + d.substring(4);
        return d.charAt(0) === "/" ? d : "~/" + d;
    }
    function extension(name) {
        const n = String(name || ""), i = n.lastIndexOf(".");
        return i > 0 && n.length - i <= 5 ? n.substring(i + 1).toUpperCase() : "FILE";
    }

    // --- Pieces -------------------------------------------------------------

    // Small caps in mono: captions, codes, places.
    component Cap: Text {
        color: launcher.pal.faint
        font.family: launcher.pal.mono
        font.weight: Font.Medium
        font.pixelSize: launcher.px(10)
        font.letterSpacing: launcher.px(10) * 0.18
        font.capitalization: Font.AllUppercase
        verticalAlignment: Text.AlignVCenter
    }

    // "03  PINNED · 10": a section's number and name.
    component IndexHead: Row {
        id: head
        property string number
        property string label
        spacing: launcher.px(11) * 0.22 * 2 + launcher.px(6)
        Cap { text: head.number; color: launcher.pal.dim; font.pixelSize: launcher.px(11); font.letterSpacing: launcher.px(11) * 0.22 }
        Cap { text: head.label; font.pixelSize: launcher.px(11); font.letterSpacing: launcher.px(11) * 0.22 }
    }

    // A registration cross.
    component Cross: Item {
        property real size: launcher.px(15)
        property color color: launcher.pal.faint
        width: size; height: size
        Rectangle { x: Math.floor(parent.width / 2); width: 1; height: parent.height; color: parent.color }
        Rectangle { y: Math.floor(parent.height / 2); height: 1; width: parent.width; color: parent.color }
    }

    // A thin bar that shows where a list is scrolled to.
    component ScrollMark: Rectangle {
        id: mark
        property Flickable view
        visible: view && view.visibleArea.heightRatio < 1
        width: 2
        x: view ? view.x + view.width - width - 3 : 0
        y: view ? view.y + view.visibleArea.yPosition * view.height : 0
        height: view ? Math.max(launcher.u, view.visibleArea.heightRatio * view.height) : 0
        color: launcher.pal.rule2
    }

    // A box with its top right corner cut: Game Mode and Shut down.
    component Chip: Item {
        id: chip
        property string label
        property bool filled: false
        property string help
        signal clicked()
        implicitWidth: chipText.implicitWidth + launcher.px(32)
        implicitHeight: launcher.px(34)
        readonly property bool hot: chipArea.containsMouse || activeFocus
        readonly property real cut: launcher.px(7)
        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                fillColor: chip.filled ? launcher.pal.text : chip.hot ? launcher.pal.lift : "transparent"
                strokeColor: chip.filled ? launcher.pal.text : chip.hot ? launcher.pal.dim : launcher.pal.rule2
                strokeWidth: 1
                joinStyle: ShapePath.MiterJoin
                startX: 0.5; startY: 0.5
                PathLine { x: chip.width - chip.cut; y: 0.5 }
                PathLine { x: chip.width - 0.5; y: chip.cut }
                PathLine { x: chip.width - 0.5; y: chip.height - 0.5 }
                PathLine { x: 0.5; y: chip.height - 0.5 }
                PathLine { x: 0.5; y: 0.5 }
            }
        }
        Rectangle {   // the one red mark on the control that ends the session
            visible: chip.filled
            anchors.right: parent.right; anchors.bottom: parent.bottom
            width: launcher.px(10); height: 2
            color: launcher.pal.red
        }
        Cap {
            id: chipText
            anchors.centerIn: parent
            text: chip.label
            color: chip.filled ? launcher.pal.reverse : launcher.pal.text
            font.letterSpacing: launcher.px(10) * 0.2
        }
        MouseArea {
            id: chipArea
            anchors.fill: parent
            hoverEnabled: true
            onClicked: chip.clicked()
            onContainsMouseChanged: launcher.hint = containsMouse ? chip.help : ""
        }
        Accessible.role: Accessible.Button
        Accessible.name: label
    }

    // A square session button in the footer; its name shows beside Game Mode.
    component IconButton: Item {
        id: btn
        property var icon
        property string label
        signal clicked()
        implicitWidth: launcher.px(34)
        implicitHeight: launcher.px(34)
        readonly property bool hot: area.containsMouse || activeFocus
        Rectangle {
            anchors.fill: parent
            color: btn.hot ? launcher.pal.lift : "transparent"
            border.width: 1
            border.color: btn.hot ? launcher.pal.dim : launcher.pal.rule2
        }
        Kirigami.Icon {
            anchors.centerIn: parent
            width: launcher.px(16)
            height: width
            source: btn.icon
            color: btn.hot ? launcher.pal.text : launcher.pal.dim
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

    // An index entry: its number and name; the current one has a red number
    // and a rule running out to the page.
    component RailButton: Item {
        id: rb
        property string number
        property string label
        property bool current
        property bool fresh
        signal clicked()
        implicitHeight: launcher.px(33)
        Layout.fillWidth: true
        readonly property bool hot: area.containsMouse
        Text {
            id: code
            width: launcher.px(18) + launcher.px(14)
            anchors.verticalCenter: parent.verticalCenter
            text: rb.number
            color: rb.current ? launcher.pal.red : launcher.pal.ghost
            font.family: launcher.pal.mono
            font.weight: Font.Medium
            font.pixelSize: launcher.px(10)
            font.letterSpacing: launcher.px(10) * 0.1
        }
        Text {
            id: name
            anchors.left: code.right
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, parent.width - x - launcher.px(16))
            text: rb.label
            elide: Text.ElideRight
            color: rb.current || rb.hot ? launcher.pal.text : launcher.pal.dim
            font.family: launcher.pal.display
            font.weight: Font.DemiBold
            font.pixelSize: launcher.px(14)
            font.letterSpacing: launcher.px(14) * 0.2
            font.capitalization: Font.AllUppercase
        }
        Rectangle {
            visible: rb.current
            anchors.left: name.right; anchors.leftMargin: launcher.px(10)
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            height: 1
            color: launcher.pal.faint
        }
        // Newly installed apps inside.
        Rectangle {
            visible: rb.fresh && !rb.current
            width: launcher.px(5); height: width
            anchors.left: name.right
            anchors.leftMargin: launcher.px(10)
            anchors.verticalCenter: name.verticalCenter
            color: launcher.pal.red
        }
        MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; onClicked: rb.clicked() }
        Accessible.role: Accessible.PageTab
        Accessible.name: label
    }

    // A bar code drawn from the user and the computer: the same one every
    // time on this machine, as on the lock screen.
    component Barcode: Canvas {
        id: bc
        property string seed
        property color color: launcher.pal.text
        onSeedChanged: requestPaint()
        onColorChanged: requestPaint()
        onWidthChanged: requestPaint()
        onPaint: {
            const g = getContext("2d"), W = width, H = height;
            g.clearRect(0, 0, W, H);
            let h = 2166136261;
            const bits = [];
            const text = seed + "#" + seed.split("").reverse().join("");
            for (let i = 0; i < text.length; ++i) {
                h = Math.imul(h ^ text.charCodeAt(i), 16777619) >>> 0;
                for (let k = 0; k < 6; k++) bits.push(1 + ((h >> (k * 3)) & 3));
            }
            const total = bits.reduce((a, b) => a + b, 0) + 8, u = W / total;
            let x = u * 2;
            g.fillStyle = color;
            g.fillRect(0, 0, u, H); g.fillRect(u * 1.6, 0, u * 0.6, H);
            bits.forEach((w, i) => { if (i % 2 === 0) g.fillRect(x, 0, w * u * 0.9, H); x += w * u; });
            g.fillRect(W - u, 0, u, H); g.fillRect(W - u * 2.2, 0, u * 0.6, H);
        }
    }

    // A dotted leader between a file's name and its place.
    component Leader: Canvas {
        property color color: launcher.pal.rule2
        implicitHeight: 1
        onColorChanged: requestPaint()
        onWidthChanged: requestPaint()
        onPaint: {
            const g = getContext("2d");
            g.clearRect(0, 0, width, height);
            g.fillStyle = color;
            for (let x = 0; x < width; x += 3) g.fillRect(x, 0, 1, 1);
        }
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

    // Registration crosses on three corners, and the spine down the right.
    Cross { x: 0; y: 0 }
    Cross { x: launcher.width - width; y: 0 }
    Cross { x: launcher.width - width; y: launcher.height - height }
    Cap {
        id: spine
        readonly property int entries: allApps ? allApps.count : 0
        readonly property var allApps: launcher.backend.categoryModel(0)
        text: "Launcher · " + entries + " entries · Index " + Qt.formatDate(new Date(), "yyyy-MM-dd")
        font.letterSpacing: launcher.px(10) * 0.3
        color: launcher.pal.ghost
        rotation: 90
        transformOrigin: Item.TopLeft
        x: launcher.width - launcher.px(12)
        y: launcher.px(240)
    }

    // Header: the user, a greeting, and this computer's code and uptime.
    Item {
        id: header
        x: launcher.px(40); y: launcher.px(34)
        width: launcher.width - 2 * launcher.px(40)
        height: launcher.px(96)

        IndexHead { id: sessionHead; number: "00"; label: "Session" }
        Text {
            id: who
            anchors.top: sessionHead.bottom
            anchors.topMargin: launcher.px(6)
            text: launcher.backend.userName
            color: launcher.pal.text
            font.family: launcher.pal.serif
            font.pixelSize: launcher.px(72)
            font.letterSpacing: -launcher.px(72) * 0.01
            width: Math.min(implicitWidth, header.width * 0.5)
            elide: Text.ElideRight
        }
        Column {
            anchors.left: who.right
            anchors.leftMargin: launcher.px(22)
            anchors.bottom: who.baseline
            anchors.bottomMargin: -launcher.px(4)
            spacing: launcher.px(4)
            Text {
                text: "@" + (launcher.backend.login || "") + (launcher.backend.host ? " · " + launcher.backend.host : "")
                color: launcher.pal.dim
                font.family: launcher.pal.mono
                font.weight: Font.Medium
                font.pixelSize: launcher.px(13)
            }
            Text {
                text: launcher.greeting()
                color: launcher.pal.dim
                font.family: launcher.pal.serif
                font.italic: true
                font.pixelSize: launcher.px(19)
            }
        }
        Column {
            anchors.right: parent.right
            anchors.bottom: who.baseline
            spacing: launcher.px(6)
            Barcode {
                anchors.right: parent.right
                width: launcher.px(180); height: launcher.px(26)
                seed: (launcher.backend.login || "") + "@" + (launcher.backend.host || "")
            }
            Cap {
                anchors.right: parent.right
                text: launcher.backend.vitals || ""
            }
        }
    }

    // Search: always has the keyboard, so typing anywhere searches.
    Item {
        id: searchBox
        x: launcher.px(40); y: launcher.px(150)
        width: launcher.width - 2 * launcher.px(40)
        height: launcher.px(56)

        Rectangle {
            anchors.fill: parent
            color: "transparent"
            border.width: 1
            border.color: search.activeFocus ? launcher.pal.rule2 : launcher.pal.line
        }
        Rectangle { x: -1; y: -1; width: 3; height: parent.height + 2; color: launcher.pal.red }
        Kirigami.Icon {
            id: glass
            x: launcher.px(18)
            anchors.verticalCenter: parent.verticalCenter
            width: launcher.px(16); height: width
            source: "photon-launcher-search"
            color: launcher.pal.dim
            isMask: true
        }
        Rectangle {
            id: bar
            anchors.left: glass.right; anchors.leftMargin: launcher.px(14)
            anchors.verticalCenter: parent.verticalCenter
            width: 1; height: launcher.px(22)
            color: launcher.pal.line
        }
        TextInput {
            id: search
            objectName: "search"
            anchors.left: bar.right
            anchors.leftMargin: launcher.px(14)
            anchors.right: keyhint.left
            anchors.rightMargin: launcher.px(14)
            anchors.verticalCenter: parent.verticalCenter
            focus: true
            color: launcher.pal.text
            selectionColor: launcher.pal.rule2
            selectedTextColor: launcher.pal.text
            font.family: launcher.uiFont
            font.pixelSize: launcher.px(17)
            clip: true
            onTextChanged: launcher.backend.query(text)
            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: search.text.length === 0
                text: "Search apps, files, settings — or describe it"
                color: launcher.pal.faint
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
        Cap {
            id: keyhint
            anchors.right: parent.right
            anchors.rightMargin: launcher.px(20)
            anchors.verticalCenter: parent.verticalCenter
            text: launcher.searching ? "01 / Enter to open" : "01 / Type to search"
        }
    }

    // The index: pages, then categories.
    Flickable {
        id: rail
        x: launcher.px(40); y: launcher.px(246)
        width: launcher.px(220)
        height: footer.y - y - launcher.px(16)
        contentHeight: railColumn.implicitHeight
        boundsBehavior: Flickable.StopAtBounds
        clip: true

        ColumnLayout {
            id: railColumn
            width: rail.width
            spacing: 0
            IndexHead { number: "02"; label: "Index"; Layout.bottomMargin: launcher.px(10) }
            RailButton {
                number: "01"; label: "Pinned"
                current: !launcher.searching && launcher.page === "pinned"
                onClicked: launcher.show("pinned")
            }
            RailButton {
                number: "02"; label: "Recent"
                current: !launcher.searching && launcher.page === "recent"
                onClicked: launcher.show("recent")
            }
            RailButton {
                number: "03"; label: "All apps"
                current: !launcher.searching && launcher.page === "category" && launcher.categoryRow === 0
                onClicked: launcher.show("category", 0)
            }
            Rectangle {
                Layout.fillWidth: true
                Layout.topMargin: launcher.px(10)
                Layout.bottomMargin: launcher.px(10)
                height: 1
                color: launcher.pal.line
            }
            Repeater {
                model: launcher.backend.categories
                delegate: RailButton {
                    required property int index
                    required property var model
                    visible: index > 0 && !model.isSeparator
                    number: launcher.two(index + 3)
                    // KDE calls apps without a category "Lost & Found".
                    label: model.display === "Lost & Found" ? "Other" : model.display
                    fresh: !!model.isNewlyInstalled
                    current: !launcher.searching && launcher.page === "category" && launcher.categoryRow === index
                    onClicked: launcher.show("category", index)
                }
            }
        }
    }
    ScrollMark { view: rail }

    Item {
        id: pageArea
        x: rail.x + rail.width + launcher.px(30); y: launcher.px(246)
        width: launcher.width - x - launcher.px(40)
        height: footer.y - y - launcher.px(16)
        clip: true

        // Pinned apps in a grid of hairlines, recent files under them.
        Flickable {
            id: pinnedPage
            anchors.fill: parent
            visible: !launcher.searching && launcher.page === "pinned"
            contentHeight: pinnedColumn.implicitHeight
            boundsBehavior: Flickable.StopAtBounds

            Column {
                id: pinnedColumn
                // room for the outer rule and the crosshairs left of the grid
                x: launcher.px(5)
                width: pinnedPage.width - x
                spacing: launcher.px(14)

                IndexHead { number: "03"; label: "Pinned · " + launcher.backend.favorites.count }

                Item {
                    width: parent.width
                    height: pinnedGrid.height
                    visible: launcher.backend.favorites.count > 0
                    // The grid's outer rules, over the filled cells only; each
                    // cell draws its own right and bottom rule. Whole pixels,
                    // so rules and crosshairs meet exactly.
                    // (every rule sits on the last pixel of a cell, so the outer
                    // ones sit one pixel outside the grid)
                    Rectangle { x: -1; y: -1; width: Math.min(pinnedGrid.count, pinnedGrid.columns) * pinnedGrid.cellWidth + 1; height: 1; color: launcher.pal.line }
                    Rectangle { x: -1; y: -1; width: 1; height: parent.height + 1; color: launcher.pal.line }
                    GridView {
                        id: pinnedGrid
                        // As many columns as fit at the mockup's cell size, three to five.
                        readonly property int columns: Math.max(3, Math.min(5, Math.floor(parent.width / launcher.px(150))))
                        readonly property int rows: Math.ceil(count / columns)
                        width: columns * cellWidth
                        cellWidth: Math.floor(parent.width / columns)
                        cellHeight: launcher.px(132)
                        height: rows * cellHeight
                        interactive: false
                        model: launcher.backend.favorites
                        currentIndex: 0
                        highlightFollowsCurrentItem: false
                        keyNavigationEnabled: true
                        delegate: Tile {}
                    }
                    // Crosshairs on the corners of the filled cells.
                    Repeater {
                        model: {
                            const pts = [], seen = {}, n = pinnedGrid.count, c = pinnedGrid.columns;
                            for (let i = 0; i < n; ++i) {
                                const col = i % c, row = Math.floor(i / c);
                                for (const [dx, dy] of [[0, 0], [1, 0], [0, 1], [1, 1]]) {
                                    const k = (col + dx) + "," + (row + dy);
                                    if (!seen[k]) { seen[k] = true; pts.push([col + dx, row + dy]); }
                                }
                            }
                            return pts;
                        }
                        delegate: Cross {
                            required property var modelData
                            size: launcher.px(9) | 1
                            x: modelData[0] * pinnedGrid.cellWidth - 1 - (size - 1) / 2
                            y: modelData[1] * pinnedGrid.cellHeight - 1 - (size - 1) / 2
                        }
                    }
                }
                Text {
                    visible: launcher.backend.favorites.count === 0
                    text: "Right-click any app and choose Pin to keep it here."
                    color: launcher.pal.dim
                    font.pixelSize: launcher.px(13)
                }

                Item { width: 1; height: launcher.px(18); visible: recentFiles.visible }
                IndexHead {
                    visible: recentFiles.visible
                    number: "04"; label: "Recent files"
                }
                ListView {
                    id: recentFiles
                    visible: launcher.backend.showRecent && count > 0
                    width: parent.width
                    height: Math.min(count, 3) * launcher.px(30)
                    interactive: false
                    clip: true
                    model: launcher.backend.recentFiles || null
                    currentIndex: -1
                    delegate: FileRow {}
                }
            }
        }
        ScrollMark { view: pinnedPage }

        // Recently used apps and files.
        ListView {
            id: recentList
            anchors.fill: parent
            anchors.rightMargin: launcher.px(8)
            visible: !launcher.searching && launcher.page === "recent"
            model: visible ? launcher.backend.recent : null
            boundsBehavior: Flickable.StopAtBounds
            header: Item {
                width: recentList.width; height: launcher.px(32)
                IndexHead { number: "02"; label: "Recent" }
            }
            delegate: Row_ { width: recentList.width }
            highlightMoveDuration: 0
        }
        ScrollMark { view: recentList }

        // A category, or every app A to Z.
        ListView {
            id: categoryList
            anchors.fill: parent
            anchors.rightMargin: launcher.px(8)
            visible: !launcher.searching && launcher.page === "category"
            model: visible ? launcher.backend.categoryModel(launcher.categoryRow) : null
            boundsBehavior: Flickable.StopAtBounds
            highlightMoveDuration: 0
            header: Item {
                width: categoryList.width; height: launcher.px(32)
                IndexHead {
                    number: launcher.two(launcher.categoryRow <= 0 ? 3 : launcher.categoryRow + 3)
                    label: launcher.categoryRow <= 0 ? "All apps · " + categoryList.count : launcher.categoryName() + " · " + categoryList.count
                }
            }
            delegate: Row_ { width: categoryList.width }
            section.property: launcher.categoryRow === 0 ? "group" : ""   // the first letter, from the apps model
            section.criteria: ViewSection.FirstCharacter
            section.delegate: Item {
                id: letter
                required property string section
                width: categoryList.width
                height: launcher.px(30)
                Cap {
                    anchors.bottom: parent.bottom; anchors.bottomMargin: launcher.px(6)
                    text: letter.section.toUpperCase()
                    color: launcher.pal.dim
                }
                Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: launcher.pal.line }
            }
        }
        ScrollMark { view: categoryList }

        // Search results, grouped by where they come from.
        ListView {
            id: searchView
            anchors.fill: parent
            anchors.rightMargin: launcher.px(8)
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
                height: launcher.px(34)
                Cap {
                    anchors.bottom: parent.bottom; anchors.bottomMargin: launcher.px(6)
                    text: group.section
                    color: group.section === "Suggested" ? launcher.pal.text : launcher.pal.dim
                }
                Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: launcher.pal.line }
            }
            Text {
                anchors.centerIn: parent
                visible: searchView.count === 0 && !launcher.backend.querying
                text: "Nothing found for “" + search.text + "”"
                color: launcher.pal.dim
                font.family: launcher.pal.serif
                font.italic: true
                font.pixelSize: launcher.px(19)
            }
        }
        ScrollMark { view: searchView }
    }

    function categoryName() {
        const m = backend.categories;
        if (!m || categoryRow < 0 || categoryRow >= m.count) return "";
        const n = (m.get ? m.get(categoryRow).display : m.data(m.index(categoryRow, 0), Qt.DisplayRole)) || "";
        return n === "Lost & Found" ? "Other" : n;
    }

    // Footer: Game Mode on the left, the session on the right.
    Item {
        id: footer
        x: 0; y: launcher.height - height
        width: launcher.width
        height: launcher.px(78)
        Rectangle { width: parent.width; height: 1; color: launcher.pal.line }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: launcher.px(40)
            anchors.rightMargin: launcher.px(40)
            spacing: launcher.px(10)

            Chip {
                label: "Game mode"
                help: "Steam's full-screen session"
                onClicked: launcher.backend.run("gamemode")
            }
            Cap {
                Layout.leftMargin: launcher.px(8)
                Layout.fillWidth: true
                elide: Text.ElideRight
                text: launcher.hint || launcher.backend.display || ""
            }
            IconButton { icon: "system-lock-screen"; label: "Lock"; onClicked: launcher.backend.session("lock-screen") }
            IconButton { icon: "system-log-out"; label: "Log out"; onClicked: launcher.backend.session("logout") }
            IconButton { icon: "system-suspend"; label: "Sleep"; onClicked: launcher.backend.session("suspend") }
            IconButton { icon: "system-reboot"; label: "Restart"; onClicked: launcher.backend.session("reboot") }
            Chip {
                label: "Shut down"
                filled: true
                help: "Turn the computer off"
                onClicked: launcher.backend.session("shutdown")
            }
        }
    }

    readonly property alias pinnedGridView: pinnedGrid

    // A pinned app: its code, the icon, its name; the current one is lifted
    // with a rule along its top.
    component Tile: Item {
        id: tile
        required property int index
        required property var model
        readonly property GridView view: GridView.view
        width: view.cellWidth
        height: view.cellHeight
        readonly property bool hot: area.containsMouse
        readonly property bool current: view.currentIndex === index && launcher.activeView === view && !area.containsMouse && launcher.keyNav
        readonly property bool lit: hot || current
        function menu() { launcher.backend.openMenu(view.model, index, tile, width / 2, height / 2, true) }

        Rectangle { anchors.fill: parent; anchors.rightMargin: 1; anchors.bottomMargin: 1; color: tile.lit ? launcher.pal.lift : "transparent" }
        Rectangle { visible: tile.lit; width: parent.width - 1; height: 2; color: launcher.pal.text }
        Rectangle { anchors.right: parent.right; width: 1; height: parent.height; color: launcher.pal.line }
        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: launcher.pal.line }
        Cap {
            x: launcher.px(10); y: launcher.px(9)
            text: "A-" + launcher.two(tile.index + 1)
            font.pixelSize: launcher.px(9)
            font.letterSpacing: launcher.px(9) * 0.14
            color: tile.lit ? launcher.pal.dim : launcher.pal.ghost
        }
        Rectangle {
            visible: !!tile.model.isNewlyInstalled
            x: parent.width - width - launcher.px(10); y: launcher.px(10)
            width: launcher.px(5); height: width
            color: launcher.pal.red
        }
        Kirigami.Icon {
            id: icon
            anchors.horizontalCenter: parent.horizontalCenter
            // icon and name centred together; a two-line name moves both up
            y: Math.round((parent.height - height - launcher.px(10) - label.height) / 2)
            width: launcher.px(56)
            height: width
            source: tile.model.decoration
        }
        Text {
            id: label
            anchors.top: icon.bottom
            anchors.topMargin: launcher.px(10)
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: launcher.px(8)
            anchors.rightMargin: launcher.px(8)
            horizontalAlignment: Text.AlignHCenter
            text: tile.model.display
            wrapMode: Text.Wrap
            maximumLineCount: 2
            elide: Text.ElideRight
            lineHeight: 0.95
            color: launcher.pal.text
            font.family: launcher.uiFont
            font.weight: Font.Medium
            font.pixelSize: launcher.px(13)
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

    // A recent file on the pinned page: its type, its name, a leader, its place.
    component FileRow: Item {
        id: file
        required property int index
        required property var model
        readonly property ListView view: ListView.view
        height: launcher.px(30)
        width: view.width
        readonly property bool hot: area.containsMouse
        Cap {
            id: kind
            width: launcher.px(54) + launcher.px(14)
            anchors.verticalCenter: parent.verticalCenter
            text: launcher.extension(file.model.display)
            color: launcher.pal.ghost
            font.letterSpacing: launcher.px(10) * 0.12
        }
        Text {
            id: fname
            anchors.left: kind.right
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, parent.width * 0.6)
            text: file.model.display
            elide: Text.ElideMiddle
            color: file.hot ? launcher.pal.text : launcher.pal.dim
            font.family: launcher.uiFont
            font.pixelSize: launcher.px(13.5)
        }
        Leader {
            anchors.left: fname.right; anchors.leftMargin: launcher.px(14)
            anchors.right: where.left; anchors.rightMargin: launcher.px(14)
            anchors.verticalCenter: parent.verticalCenter
            height: 1
        }
        Cap {
            id: where
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, parent.width * 0.3)
            elide: Text.ElideLeft
            text: launcher.place(file.model.description)
        }
        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: mouse => {
                if (mouse.button === Qt.RightButton)
                    launcher.backend.openMenu(file.view.model, file.index, file, mouse.x, mouse.y, false);
                else
                    launcher.backend.activate(file.view.model, file.index);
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
        readonly property ListView list: ListView.view
        readonly property var view: list
        height: launcher.px(44)
        readonly property bool hot: area.containsMouse
        readonly property bool current: view && view.currentIndex === index && launcher.activeView === view && !area.containsMouse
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
        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: launcher.pal.line; opacity: 0.6 }
        Kirigami.Icon {
            id: ricon
            x: launcher.px(12)
            anchors.verticalCenter: parent.verticalCenter
            width: launcher.px(28)
            height: width
            source: row.model.decoration
        }
        Text {
            id: name
            anchors.left: ricon.right
            anchors.leftMargin: launcher.px(14)
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, parent.width - x - launcher.u * 8)
            text: row.model.display
            elide: Text.ElideRight
            color: launcher.pal.text
            font.family: launcher.uiFont
            font.pixelSize: launcher.px(14)
        }
        Rectangle {
            visible: !!row.model.isNewlyInstalled
            width: launcher.px(5); height: width
            anchors.left: name.right; anchors.leftMargin: launcher.px(8)
            anchors.verticalCenter: name.verticalCenter
            color: launcher.pal.red
        }
        Cap {
            id: desc
            text: row.model.description || ""
            elide: Text.ElideRight
            anchors.verticalCenter: parent.verticalCenter
            x: Math.max(name.x + name.width + launcher.u, parent.width - width - launcher.px(12))
            width: Math.min(implicitWidth, parent.width - name.x - name.width - launcher.u * 1.6)
            horizontalAlignment: Text.AlignRight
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
