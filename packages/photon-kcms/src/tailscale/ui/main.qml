// Tailscale (D-44): this computer on your private network.
// Backend: photon-tailscale. Reading never asks for a password: tailscaled's
// socket lets any user read. Turning Tailscale on, off, or offering this
// computer as an exit node go through pkexec; "on" makes the user its
// operator, so every other switch here works without a password after that.
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kcmutils as KCM
import org.photon.ui as P

KCM.SimpleKCM {
    id: page

    function json(key) {
        const r = kcm.results[key]
        if (!r || !r.ok) return null
        try { return JSON.parse(r.out) } catch (e) { return null }
    }
    readonly property bool installed: kcm.have("photon-tailscale")
    readonly property var st: json("status")
    readonly property bool serviceOn: !!st && st.service.active
    readonly property string backend: st ? st.backend : ""
    readonly property bool needsLogin: serviceOn && (backend === "NeedsLogin" || backend === "NoState")
    readonly property bool signedIn: serviceOn && ["Running", "Stopped", "Starting", "NeedsMachineAuth"].indexOf(backend) >= 0
    readonly property bool connected: backend === "Running"
    readonly property var peers: st ? st.peers : []
    readonly property var exitOptions: peers.filter(p => p.exitNodeOption)
    readonly property int online: peers.filter(p => p.online).length
    // Busy with a change; the regular status read does not count.
    readonly property bool working: kcm.busy.some(k => k !== "status")
    property string loginUrl: ""
    // Devices that share a network (subnet routes), and whether Tailscale
    // says routes are offered but not used here.
    readonly property var sharers: peers.filter(p => p.routes && p.routes.length > 0)
    readonly property bool routesWaiting: !!st && !st.prefs.acceptRoutes
        && (sharers.length > 0 || st.health.some(h => h.indexOf("accept-routes") >= 0))
    // Tailscale's own warnings, minus the ones this page answers with a switch.
    readonly property var warnings: st ? st.health.filter(h => h.indexOf("accept-routes") < 0) : []

    function refresh() { if (installed) kcm.run("status", ["photon-tailscale", "status", "--json"]) }
    // Operator changes run directly; anything else asks through pkexec.
    function change(key, args) {
        const argv = ["photon-tailscale"].concat(args)
        kcm.run(key, st && st.canChange ? argv : ["pkexec"].concat(argv))
    }
    function root(key, args) { kcm.run(key, ["pkexec", "photon-tailscale"].concat(args)) }
    function err(key) {
        const r = kcm.results[key]
        if (!r || r.ok || kcm.busy.indexOf(key) >= 0) return ""
        // pkexec: 126 = the password dialog was dismissed.
        if (r.code === 126) return ""
        return (r.err || i18n("That did not work.")).replace(/^photon-tailscale: /, "")
    }
    function ago(iso) {
        if (!iso || iso.startsWith("0001")) return ""
        const m = Math.round((Date.now() - Date.parse(iso)) / 60000)
        if (isNaN(m)) return ""
        if (m < 2) return i18n("seen just now")
        if (m < 90) return i18n("seen %1 minutes ago", m)
        if (m < 48 * 60) return i18n("seen %1 hours ago", Math.round(m / 60))
        return i18n("seen %1 days ago", Math.round(m / 1440))
    }
    function osName(os) {
        const names = { "linux": "Linux", "windows": "Windows", "macOS": "macOS", "iOS": "iOS", "android": "Android", "freebsd": "FreeBSD" }
        return names[os] || os
    }

    Component.onCompleted: refresh()
    Timer {
        interval: page.loginUrl.length > 0 ? 2000 : 5000
        repeat: true
        running: page.visible && page.installed
        onTriggered: page.refresh()
    }
    Connections {
        target: kcm
        function onFinished(key, ok) {
            if (key === "status") {
                if (page.connected) page.loginUrl = ""
                return
            }
            if (key === "on" && ok) {
                page.refresh()
                // Turned on for the first time: go straight on to signing in.
                kcm.run("login", ["photon-tailscale", "login"])
                return
            }
            if (key === "login" && ok) {
                const out = kcm.results.login.out.trim()
                if (out.startsWith("https://")) {
                    page.loginUrl = out
                    Qt.openUrlExternally(out)
                }
            }
            page.refresh()
        }
    }

    background: Rectangle { color: P.Tokens.bg_0 }

    ColumnLayout {
        width: parent.width
        spacing: 16

        P.Hero {
            title: i18n("Tailscale")
            subtitle: i18n("Your own private network. Reach this computer from your phone or laptop wherever you are, and reach your other devices from here, without opening anything to the internet.")
            trailing: P.StatusPill {
                visible: page.installed && !!page.st
                level: page.connected ? "ok" : page.needsLogin ? "warn" : "off"
                text: !page.serviceOn ? i18n("Off")
                    : page.connected ? i18n("Connected")
                    : page.needsLogin ? i18n("Not signed in")
                    : page.backend === "Starting" ? i18n("Connecting")
                    : i18n("Disconnected")
            }
        }

        QQC2.Label {
            visible: !page.installed
            text: i18n("Tailscale for Photon (photon-tailscale) is not installed.")
            color: P.Tokens.warn
        }

        // ── Off ─────────────────────────────────────────────────────────
        P.Panel {
            title: i18n("Tailscale")
            visible: page.installed && !!page.st && !page.serviceOn
            P.SettingRow {
                label: i18n("Turn on Tailscale")
                hint: i18n("Starts Tailscale now and at every start-up, then opens the sign-in page in your browser. Asks for your password once; after that, everything on this page works without it.")
                P.PhotonButton {
                    primary: true
                    text: i18n("Turn on")
                    enabled: !page.working
                    onClicked: page.root("on", ["on"])
                }
            }
            QQC2.Label {
                visible: page.err("on").length > 0
                text: page.err("on")
                color: P.Tokens.danger
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }
        }

        // ── Sign in ─────────────────────────────────────────────────────
        P.Panel {
            title: i18n("Sign in")
            visible: page.needsLogin
            active: page.loginUrl.length > 0
            P.SettingRow {
                label: page.loginUrl.length ? i18n("Finish signing in in your browser") : i18n("Sign in to your tailnet")
                hint: page.loginUrl.length ? i18n("This page moves on by itself once you have signed in. If the browser did not open, copy the address.")
                                           : i18n("With Google, Microsoft, GitHub, Apple or your own identity provider. New to Tailscale? Signing in creates your tailnet.")
                P.PhotonButton {
                    visible: page.loginUrl.length > 0
                    text: i18n("Copy address")
                    onClicked: kcm.copyText(page.loginUrl)
                }
                P.PhotonButton {
                    primary: page.loginUrl.length === 0
                    text: page.loginUrl.length ? i18n("Open again") : i18n("Sign in")
                    enabled: !page.working
                    onClicked: page.loginUrl.length ? Qt.openUrlExternally(page.loginUrl) : page.change("login", ["login"])
                }
            }
            QQC2.Label {
                visible: page.loginUrl.length > 0
                text: page.loginUrl
                color: P.Tokens.text_1
                font.family: P.Tokens.fontMono
                wrapMode: Text.WrapAnywhere
                Layout.fillWidth: true
            }
            QQC2.Label {
                visible: page.err("login").length > 0
                text: page.err("login")
                color: P.Tokens.danger
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }
        }

        // ── Connection ──────────────────────────────────────────────────
        P.Panel {
            title: i18n("Connection")
            visible: page.signedIn
            active: page.connected
            P.SettingRow {
                label: i18n("Connected to your tailnet")
                hint: page.connected ? i18n("Your devices can reach this computer, and it can reach them.")
                                     : i18n("Disconnected: you stay signed in, nothing reaches this computer over Tailscale.")
                QQC2.Switch {
                    checked: page.connected
                    enabled: !page.working
                    onToggled: page.change("connect", [checked ? "connect" : "disconnect"])
                }
            }
            P.SettingRow {
                label: i18n("Account")
                hint: page.st ? [page.st.account.name, page.st.account.login, page.st.tailnet.name && page.st.tailnet.name !== page.st.account.login ? i18n("tailnet %1", page.st.tailnet.name) : ""].filter(s => s && s.length).join(" · ") : ""
                P.PhotonButton {
                    text: i18n("Sign out")
                    enabled: !page.working
                    onClicked: page.change("logout", ["logout"])
                }
            }
            P.SettingRow {
                visible: !!page.st && !!page.st.self
                label: i18n("This computer")
                hint: page.st && page.st.self ? [page.st.self.dns || page.st.self.name, page.st.self.ips.join("  ")].filter(s => s.length).join("\n") : ""
                P.PhotonButton {
                    text: i18n("Copy address")
                    onClicked: kcm.copyText(page.st.self.ipv4 || page.st.self.ips[0])
                }
            }
            P.SettingRow {
                label: i18n("Use networks your devices share")
                hint: {
                    const shared = page.sharers.map(p => i18n("%1 (%2)", p.name, p.routes.join(", "))).join(", ")
                    if (page.routesWaiting)
                        return shared.length ? i18n("%1 shares its network. Turn this on to reach the devices on it from here.", shared)
                                             : i18n("One of your devices shares its network. Turn this on to reach the devices on it from here.")
                    if (page.st && page.st.prefs.acceptRoutes)
                        return shared.length ? i18n("On: this computer reaches %1.", shared)
                                             : i18n("On: when one of your devices shares its network, this computer reaches it.")
                    return i18n("Reach whole networks one of your devices shares, such as the home network behind your NAS. None is shared right now.")
                }
                P.StatusPill {
                    visible: page.routesWaiting
                    level: "warn"
                    text: i18n("Available")
                }
                QQC2.Switch {
                    checked: !!page.st && page.st.prefs.acceptRoutes
                    enabled: !page.working
                    onToggled: page.change("routes", ["set", "routes", checked ? "on" : "off"])
                }
            }
            QQC2.Label {
                visible: page.backend === "NeedsMachineAuth"
                text: i18n("Your tailnet needs to approve this computer first: open the admin console and approve it.")
                color: P.Tokens.warn
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }
            Repeater {
                model: page.warnings
                delegate: QQC2.Label {
                    required property string modelData
                    text: modelData
                    color: P.Tokens.warn
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                }
            }
            QQC2.Label {
                readonly property string e: page.err("connect") || page.err("logout") || page.err("routes")
                visible: e.length > 0
                text: e
                color: P.Tokens.danger
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }
        }

        // ── Exit node ───────────────────────────────────────────────────
        P.Panel {
            title: i18n("Exit node")
            visible: page.signedIn
            active: !!page.st && !!page.st.exitNode
            P.SettingRow {
                label: i18n("Send internet traffic through")
                hint: page.exitOptions.length === 0 ? i18n("None of your devices offers itself as an exit node yet.")
                    : page.st && page.st.exitNode ? i18n("Websites see the internet connection of %1.", page.st.exitNode.name)
                    : i18n("Off: internet traffic goes out through this network as usual.")
                QQC2.ComboBox {
                    id: exitBox
                    readonly property var options: [{ name: i18n("None"), ipv4: "none", online: true }].concat(page.exitOptions)
                    model: options.map(o => o.online ? o.name : i18n("%1 (offline)", o.name))
                    currentIndex: {
                        const cur = page.st && page.st.exitNode ? page.st.exitNode.ipv4 : "none"
                        return Math.max(0, options.findIndex(o => o.ipv4 === cur))
                    }
                    enabled: !page.working && page.exitOptions.length > 0
                    onActivated: index => page.change("exit", ["set", "exit-node", options[index].ipv4 || options[index].name])
                }
            }
            P.SettingRow {
                visible: !!page.st && !!page.st.exitNode
                label: i18n("Allow local network access")
                hint: i18n("Printers, the NAS and other devices at home stay reachable while traffic goes through the exit node.")
                QQC2.Switch {
                    checked: !!page.st && page.st.prefs.allowLan
                    enabled: !page.working
                    onToggled: page.change("lan", ["set", "lan", checked ? "on" : "off"])
                }
            }
            P.SettingRow {
                label: i18n("Offer this computer as an exit node")
                hint: page.st && page.st.prefs.offerExit ? i18n("Offered. Approve it once in the admin console (the machine's Edit route settings), then your phone can use this computer's connection from anywhere.")
                                                         : i18n("Lets your other devices use this computer's internet connection, for example your home connection while travelling. Asks for your password.")
                QQC2.Switch {
                    checked: !!page.st && page.st.prefs.offerExit
                    enabled: !page.working
                    onToggled: page.root("offer", ["offer-exit", checked ? "on" : "off"])
                }
            }
            QQC2.Label {
                readonly property string e: page.err("exit") || page.err("lan") || page.err("offer")
                visible: e.length > 0
                text: e
                color: P.Tokens.danger
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }
        }

        // ── Devices ─────────────────────────────────────────────────────
        P.Panel {
            title: i18n("Devices · %1 online", page.online)
            visible: page.signedIn
            QQC2.Label {
                visible: page.peers.length === 0
                text: i18n("No other devices yet. Install Tailscale on your phone or laptop and sign in with the same account.")
                color: P.Tokens.text_1
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }
            Repeater {
                model: page.peers
                delegate: P.SettingRow {
                    required property var modelData
                    label: modelData.name
                    hint: [modelData.ipv4, page.osName(modelData.os),
                           modelData.online ? (modelData.direct ? i18n("direct") : modelData.relay ? i18n("relayed via %1", modelData.relay) : "")
                                            : page.ago(modelData.lastSeen),
                           modelData.exitNode ? i18n("exit node in use") : "",
                           modelData.routes && modelData.routes.length ? i18n("shares %1", modelData.routes.join(", ")) : ""].filter(s => s && s.length).join(" · ")
                    P.StatusPill {
                        level: modelData.online ? "ok" : "off"
                        text: modelData.online ? i18n("Online") : i18n("Offline")
                    }
                    P.PhotonButton {
                        text: i18n("Copy")
                        onClicked: kcm.copyText(page.st.tailnet.magicDNS && modelData.dns ? modelData.dns : modelData.ipv4)
                    }
                }
            }
        }

        // ── Settings ────────────────────────────────────────────────────
        P.Panel {
            title: i18n("Settings")
            visible: page.signedIn
            P.SettingRow {
                label: i18n("Use Tailscale DNS")
                hint: page.st && page.st.dns !== "resolved"
                      ? i18n("Device names (MagicDNS) need systemd-resolved, which is not in use; turn Tailscale off and on again to set it up.")
                      : i18n("Reach your devices by name, like %1, and use the DNS settings of your tailnet.", page.peers.length ? page.peers[0].name : "nas")
                QQC2.Switch {
                    checked: !!page.st && page.st.prefs.acceptDNS
                    enabled: !page.working
                    onToggled: page.change("dns", ["set", "dns", checked ? "on" : "off"])
                }
            }
            P.SettingRow {
                label: i18n("Tailscale SSH")
                hint: i18n("Your tailnet's access rules decide who may log in here over SSH, with no keys to copy. Separate from Remote access, which stays as it is.")
                QQC2.Switch {
                    checked: !!page.st && page.st.prefs.ssh
                    enabled: !page.working
                    onToggled: page.change("ssh", ["set", "ssh", checked ? "on" : "off"])
                }
            }
            QQC2.Label {
                readonly property string e: page.err("dns") || page.err("ssh")
                visible: e.length > 0
                text: e
                color: P.Tokens.danger
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }
        }

        // ── More ────────────────────────────────────────────────────────
        P.Panel {
            title: i18n("More")
            visible: page.installed && page.serviceOn
            P.SettingRow {
                label: i18n("Admin console")
                hint: i18n("Devices, access rules, keys and exit node approval, on tailscale.com.")
                P.PhotonButton {
                    text: i18n("Open")
                    onClicked: Qt.openUrlExternally("https://login.tailscale.com/admin/machines")
                }
            }
            P.SettingRow {
                label: i18n("Turn off Tailscale")
                hint: i18n("Stops Tailscale now and at start-up. You stay signed in for when it is turned on again.")
                P.PhotonButton {
                    text: i18n("Turn off")
                    enabled: !page.working
                    onClicked: page.root("off", ["off"])
                }
            }
            QQC2.Label {
                visible: page.err("off").length > 0
                text: page.err("off")
                color: P.Tokens.danger
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }
            QQC2.Label {
                visible: !!page.st && page.st.version.length > 0
                text: i18n("Tailscale %1, from Arch Linux, updated with the system.", page.st ? page.st.version.split("-")[0] : "")
                color: P.Tokens.text_1
                font.pixelSize: P.Tokens.fsSm
            }
        }
    }
}
