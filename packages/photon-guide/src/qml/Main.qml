// Photon Guide: the user guide (docs/guide) as a dossier. The chapters on a
// rail like Control Center's, the open chapter as a printed sheet, and the
// sections of the chapter down the right edge.
//
// Context: `guide` ({chapters: [...]}, from build-guide.py), `app` (openUrl,
// openPage, copy, readFile) and `startChapter` ("05" / "05-secure-boot#set-it-up").
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.photon.ui as P

QQC2.ApplicationWindow {
    id: win
    width: 1280
    height: 820
    minimumWidth: 900
    minimumHeight: 560
    visible: true
    title: qsTr("Photon Guide")
    color: P.Tokens.paper

    readonly property var chapters: guide.chapters || []
    property int current: 0
    property var history: []
    readonly property var chapter: chapters[current] || null

    // "05", "secure-boot", "05-secure-boot#set-it-up" or a page id.
    function find(ref) {
        ref = String(ref || "")
        const id = ref.split("#")[0]
        for (let i = 0; i < chapters.length; i++) {
            const c = chapters[i]
            if (c.id === id || c.id.slice(0, 2) === id || c.id.slice(3) === id || (c.page && c.page === id))
                return i
        }
        return -1
    }
    function go(ref, remember) {
        const i = find(ref)
        if (i < 0) return
        if (remember !== false && i !== current) history = history.concat([current])
        current = i
        sheet.show(String(ref).split("#")[1] || "")
    }
    function back() {
        if (history.length === 0) return
        const h = history.slice()
        current = h.pop()
        history = h
        sheet.show("")
    }
    function link(url) {
        if (url.startsWith("guide:")) go(url.slice(6))
        else app.openUrl(url)
    }

    Component.onCompleted: if (startChapter.length) go(startChapter, false)

    Shortcut { sequences: [StandardKey.Find, "/"]; onActivated: rail.focusSearch() }
    Shortcut { sequences: ["Alt+Left", "Backspace"]; onActivated: win.back() }
    Shortcut { sequences: ["Ctrl+PgDown", "Alt+Down"]; onActivated: win.go(win.chapters[Math.min(win.current + 1, win.chapters.length - 1)].id) }
    Shortcut { sequences: ["Ctrl+PgUp", "Alt+Up"]; onActivated: win.go(win.chapters[Math.max(win.current - 1, 0)].id) }
    Shortcut { sequences: [StandardKey.Quit, "Ctrl+W"]; onActivated: Qt.quit() }

    RowLayout {
        anchors.fill: parent
        spacing: 0

        Rail {
            id: rail
            Layout.fillHeight: true
            Layout.preferredWidth: 300
            chapters: win.chapters
            current: win.current
            onOpen: (ref) => win.go(ref)
        }

        Sheet {
            id: sheet
            Layout.fillWidth: true
            Layout.fillHeight: true
            chapter: win.chapter
            count: win.chapters.length
            canBack: win.history.length > 0
            next: win.chapters[win.current + 1] || null
            onLink: (url) => win.link(url)
            onBack: win.back()
        }
    }
}
