/*
    SPDX-FileCopyrightText: 2026 Photon Orchestrator
    SPDX-License-Identifier: GPL-2.0-or-later
*/
// Photon Launcher: the panel button and Plasma's side of the launcher. The
// models are Plasma's own (the kicker module Kickoff uses too); the window is
// Launcher.qml, which reaches everything here through `backend`.
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Window
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.extras as PlasmaExtras
import org.kde.plasma.plasma5support as P5Support
import org.kde.plasma.private.kicker as Kicker
import org.kde.coreaddons as KCoreAddons
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: root

    Plasmoid.icon: Plasmoid.configuration.icon || "start-here-kde"
    preferredRepresentation: compactRepresentation
    hideOnWindowDeactivate: !Plasmoid.configuration.pin
    switchWidth: Kirigami.Units.gridUnit * 30
    switchHeight: Kirigami.Units.gridUnit * 24

    // --- Models -----------------------------------------------------------

    // Where the pinned apps are kept. A launcher that replaced Kickoff reads
    // Kickoff's (photon-migrate 0004 sets favoritesClient, possibly after start).
    readonly property string favoritesClient: Plasmoid.configuration.favoritesClient
        || ("org.photon.launcher.favorites.instance-" + Plasmoid.id)
    onFavoritesClientChanged: rootModel.favoritesModel.initForClient(favoritesClient)

    readonly property Kicker.RootModel rootModel: Kicker.RootModel {
        autoPopulate: false
        appletInterface: root
        appNameFormat: 0                     // the name only; the generic name is the description
        flat: true
        sorted: true
        showSeparators: false
        showRootSeparator: false
        showTopLevelItems: true
        showAllApps: true                    // row 0: every app, A to Z
        showAllAppsCategorized: false
        showRecentApps: false
        showRecentDocs: false
        showPowerSession: false
        showFavoritesPlaceholder: false
        highlightNewlyInstalledApps: true

        Component.onCompleted: {
            favoritesModel.initForClient(root.favoritesClient);
            if (!Plasmoid.configuration.favoritesPortedToKAstats) {
                if (favoritesModel.count < 1)
                    favoritesModel.portOldFavorites(Plasmoid.configuration.favorites);
                Plasmoid.configuration.favoritesPortedToKAstats = true;
            }
        }
    }

    readonly property Kicker.RunnerModel runnerModel: Kicker.RunnerModel {
        appletInterface: root
        mergeResults: true
        favoritesModel: root.rootModel.favoritesModel
    }

    readonly property Kicker.RecentUsageModel recentModel: Kicker.RecentUsageModel {
        favoritesModel: root.rootModel.favoritesModel
        shownItems: Kicker.RecentUsageModel.AppsAndDocs
    }

    // Files only, for the pinned page's "Recent files".
    readonly property Kicker.RecentUsageModel recentFilesModel: Kicker.RecentUsageModel {
        favoritesModel: root.rootModel.favoritesModel
        shownItems: Kicker.RecentUsageModel.OnlyDocs
    }

    readonly property Kicker.SystemModel systemModel: Kicker.SystemModel {
        favoritesModel: root.rootModel.systemFavoritesModel
    }

    readonly property KCoreAddons.KUser kuser: KCoreAddons.KUser {}

    // Roles of the kicker models (Kicker:: in actionlist.h; not exported to QML).
    readonly property int favoriteIdRole: Qt.UserRole + 3
    readonly property int actionListRole: Qt.UserRole + 9

    P5Support.DataSource {
        id: shell
        engine: "executable"
        onNewData: sourceName => disconnectSource(sourceName)
    }

    // --- The active Look ----------------------------------------------------

    // photon-look links the chosen Look's Look.qml into the user's data folder
    // (no link: the built-in palette). Plasma keeps running when the Look
    // changes, so look again at start, each time the launcher opens, and
    // shortly after the Plasma style changes (photon-look switches that first).
    readonly property LookPalette lookPalette: LookPalette {}

    P5Support.DataSource {
        id: lookProbe
        engine: "executable"
        readonly property string command: 'f="${XDG_DATA_HOME:-$HOME/.local/share}/photon/look/Look.qml"; '
            + '[ -e "$f" ] && printf "%s?%s" "$(readlink -f "$f")" "$(stat -L -c %Y "$f")"; true'
        onNewData: (sourceName, data) => {
            const out = (data.stdout || "").trim();
            root.lookPalette.source = out ? "file://" + out : "";
            disconnectSource(sourceName);
        }
    }
    function checkLook() {
        lookProbe.connectSource(lookProbe.command);
        vitalsProbe.connectSource(vitalsProbe.command);
    }

    // What Game Mode will run at: the screen's size, then Steam's compositor.
    readonly property string displayLine: {
        const w = Math.round(Screen.width * Screen.devicePixelRatio), h = Math.round(Screen.height * Screen.devicePixelRatio);
        const name = w >= 7680 ? "8K" : w >= 3840 ? "4K" : w >= 2560 && h >= 1440 ? "1440p" : w >= 1920 ? "1080p" : w + "×" + h;
        return w > 0 ? name + " · Gamescope" : "Gamescope";
    }

    // Uptime and load for the header ("UP 2H 58M · LOAD 1.69"), read when the launcher opens.
    property string vitals: ""
    P5Support.DataSource {
        id: vitalsProbe
        engine: "executable"
        readonly property string command: "cat /proc/uptime /proc/loadavg"
        onNewData: (sourceName, data) => {
            const f = (data.stdout || "").split(/\s+/);
            const up = Math.floor(Number(f[0]) / 60), load = Number(f[2]);
            if (!isNaN(up) && !isNaN(load)) {
                const d = Math.floor(up / 1440), h = Math.floor(up % 1440 / 60), m = up % 60;
                root.vitals = "Up " + (d ? d + "d " : "") + h + "h " + m + "m · Load " + load.toFixed(2);
            }
            disconnectSource(sourceName);
        }
    }
    Timer {
        id: lookSettle
        interval: 2000
        onTriggered: root.checkLook()
    }
    readonly property color plasmaStyle: Kirigami.Theme.backgroundColor
    onPlasmaStyleChanged: lookSettle.restart()
    onExpandedChanged: if (root.expanded) root.checkLook()
    Component.onCompleted: checkLook()

    // --- What Launcher.qml calls ------------------------------------------

    readonly property QtObject backend: QtObject {
        readonly property QtObject lookPalette: root.lookPalette
        readonly property var favorites: root.rootModel.favoritesModel
        readonly property var categories: root.rootModel
        readonly property var recent: root.recentModel
        readonly property var recentFiles: root.recentFilesModel
        readonly property string login: root.kuser.loginName
        readonly property string host: root.kuser.host
        readonly property string vitals: root.vitals
        readonly property string display: root.displayLine
        readonly property var results: root.runnerModel.count > 0 ? root.runnerModel.modelForRow(0) : null
        readonly property bool querying: root.runnerModel.querying
        readonly property bool showRecent: Plasmoid.configuration.showRecent
        readonly property string userName: root.kuser.fullName || root.kuser.loginName
        readonly property string userLine: "// " + root.kuser.loginName + "@" + root.kuser.host
        readonly property url avatar: root.kuser.faceIconUrl

        function categoryModel(row) {
            return row >= 0 && row < root.rootModel.count ? root.rootModel.modelForRow(row) : null;
        }
        function query(text) {
            root.runnerModel.query = text;
        }
        function activate(model, index) {
            if (!model) return;
            model.trigger(index, "", null);
            root.expanded = false;
        }
        function session(id) {
            for (let i = 0; i < root.systemModel.count; ++i) {
                const idx = root.systemModel.index(i, 0);
                if (root.systemModel.data(idx, root.favoriteIdRole) === id) {
                    root.expanded = false;
                    root.systemModel.trigger(i, "", null);
                    return;
                }
            }
            // Fallbacks when the model does not offer it.
            const commands = {
                "lock-screen": "loginctl lock-session",
                "logout": "qdbus6 org.kde.LogoutPrompt /LogoutPrompt promptLogout",
                "suspend": "systemctl suspend",
                "reboot": "qdbus6 org.kde.LogoutPrompt /LogoutPrompt promptReboot",
                "shutdown": "qdbus6 org.kde.LogoutPrompt /LogoutPrompt promptShutDown",
            };
            if (commands[id]) { root.expanded = false; shell.connectSource(commands[id]); }
        }
        function run(what) {
            const commands = {
                "gamemode": "photon-gamemode switch game",
                "controlcenter": "photon-control-center",
                "home": "xdg-open \"$HOME\"",
            };
            if (commands[what]) {
                root.expanded = false;
                shell.connectSource(commands[what]);
            }
        }
        function openMenu(model, index, item, x, y, pinnedView) {
            root.openMenu(model, index, item, x, y, pinnedView);
        }
        function close() {
            root.expanded = false;
        }
    }

    // --- Right-click menu ---------------------------------------------------

    property var menuModel: null
    property int menuIndex: -1
    property var menuActions: []

    PlasmaExtras.Menu {
        id: menu
        placement: PlasmaExtras.Menu.BottomPosedLeftAlignedPopup
    }
    Instantiator {
        model: root.menuActions
        delegate: PlasmaExtras.MenuItem {
            required property var modelData
            text: modelData.text || ""
            icon: modelData.icon || null
            separator: modelData.type === "separator"
            section: modelData.type === "title"
            enabled: modelData.type !== "title" && (modelData.enabled === undefined || modelData.enabled)
            onClicked: root.menuTriggered(modelData)
        }
        onObjectAdded: (index, object) => menu.addMenuItem(object)
        onObjectRemoved: (index, object) => menu.removeMenuItem(object)
    }

    function modelValue(model, index, role) {
        return model.data(model.index(index, 0), role);
    }

    function openMenu(model, index, item, x, y, pinnedView) {
        if (!model) return;
        const favs = rootModel.favoritesModel;
        const id = modelValue(model, index, favoriteIdRole) || "";
        const own = modelValue(model, index, actionListRole) || [];
        const actions = [];
        if (id) {
            if (favs.isFavorite(id)) {
                actions.push({ text: "Unpin", icon: "window-unpin", actionId: "_photon_unpin", favoriteId: id });
                if (pinnedView) {
                    actions.push({ text: "Move earlier", icon: "go-previous", actionId: "_photon_move", from: index, to: index - 1, enabled: index > 0 });
                    actions.push({ text: "Move later", icon: "go-next", actionId: "_photon_move", from: index, to: index + 1, enabled: index < favs.count - 1 });
                }
            } else {
                actions.push({ text: "Pin", icon: "window-pin", actionId: "_photon_pin", favoriteId: id });
            }
        }
        if (own.length) {
            if (actions.length) actions.push({ type: "separator" });
            for (const a of own) actions.push(a);
        }
        if (!actions.length) return;
        menuModel = model;
        menuIndex = index;
        menuActions = actions;
        menu.visualParent = item;
        menu.open(x, y);
    }

    function menuTriggered(a) {
        const favs = rootModel.favoritesModel;
        if (a.actionId === "_photon_pin") favs.addFavorite(a.favoriteId);
        else if (a.actionId === "_photon_unpin") favs.removeFavorite(a.favoriteId);
        else if (a.actionId === "_photon_move") favs.moveRow(a.from, a.to);
        else if (menuModel && menuModel.trigger(menuIndex, a.actionId, a.actionArgument)) expanded = false;
    }

    // --- Representations ----------------------------------------------------

    compactRepresentation: MouseArea {
        id: button
        hoverEnabled: true
        property bool wasExpanded
        onPressed: wasExpanded = root.expanded
        onClicked: root.expanded = !wasExpanded
        Layout.minimumWidth: Plasmoid.formFactor === PlasmaCore.Types.Vertical ? 0 : height
        Layout.minimumHeight: Plasmoid.formFactor === PlasmaCore.Types.Vertical ? width : 0
        Accessible.name: Plasmoid.title
        Accessible.role: Accessible.Button

        // A chosen icon replaces the mark.
        Kirigami.Icon {
            anchors.fill: parent
            visible: Plasmoid.configuration.icon !== ""
            source: Plasmoid.configuration.icon
            active: button.containsMouse
        }
        // Photon's mark: a cut-corner frame round a point; the point turns red while open.
        Item {
            visible: Plasmoid.configuration.icon === ""
            anchors.centerIn: parent
            width: Math.min(parent.width, parent.height) * 0.62
            height: width
            ChamferRect {
                anchors.fill: parent
                cut: width * 0.28
                strokeWidth: Math.max(1.5, width / 14)
                stroke: button.containsMouse || root.expanded ? root.lookPalette.text : root.lookPalette.mix(root.lookPalette.text, root.lookPalette.dim, 0.35)
            }
            Rectangle {
                anchors.centerIn: parent
                width: parent.width * 0.26
                height: width
                color: root.expanded ? root.lookPalette.red : root.lookPalette.text
            }
        }
    }

    fullRepresentation: Launcher {
        id: launcher
        backend: root.backend
        focus: true
        Layout.minimumWidth: Kirigami.Units.gridUnit * 40
        Layout.minimumHeight: Kirigami.Units.gridUnit * 28
        Layout.preferredWidth: implicitWidth
        Layout.preferredHeight: implicitHeight
        Component.onCompleted: root.rootModel.refresh()
        Connections {
            target: root
            function onExpandedChanged() {
                if (root.expanded) launcher.reset();
            }
        }
    }
}
