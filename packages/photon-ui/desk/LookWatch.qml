// Keeps org.photon.ui's Tokens on the active Look inside plasmashell, which
// never restarts. photon-look links the chosen Look's Look.qml into the
// user's data folder (no link: the built-in palette) and switches the colour
// scheme first, so look again shortly after the scheme changes, and every few
// minutes in case it did not. The Look's own path plus its time stamp makes
// a new URL for each Look, so QML's component cache never returns the old one.
// Used by Plasma widgets only: it needs plasma5support.
import QtQuick
import org.kde.plasma.plasma5support as P5Support
import org.kde.kirigami as Kirigami
import org.photon.ui as P

Item {
    id: watch
    visible: false

    readonly property string command: 'f="${XDG_DATA_HOME:-$HOME/.local/share}/photon/look/Look.qml"; '
        + '[ -e "$f" ] && printf "%s?%s" "$(readlink -f "$f")" "$(stat -L -c %Y "$f")"; true'
    function check() { probe.connectSource(command) }

    P5Support.DataSource {
        id: probe
        engine: "executable"
        onNewData: (sourceName, data) => {
            const out = (data.stdout || "").trim()
            P.Tokens.useLook(out ? "file://" + out : "")
            disconnectSource(sourceName)
        }
    }

    readonly property color scheme: Kirigami.Theme.backgroundColor
    onSchemeChanged: { soon.restart(); later.restart() }
    Timer { id: soon; interval: 2500; onTriggered: watch.check() }
    Timer { id: later; interval: 8000; onTriggered: watch.check() }
    Timer { interval: 300000; repeat: true; running: true; onTriggered: watch.check() }
    Component.onCompleted: check()
}
