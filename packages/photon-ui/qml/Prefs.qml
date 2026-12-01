// Per-user UI preferences that are not design tokens: read from
// ~/.config/photon/ui.conf (written by photon-apple and Control Center).
//
// Prefs.shortcut("Ctrl+Shift+C") gives "Ctrl+Shift+C", or "⇧⌘C" / "⌃⇧C" when
// the user turned on Apple key symbols (D-25). With Mac-style shortcuts on,
// ⌘ does what Control does, so Control is shown as ⌘; without them the ⌘ key
// is Meta, so Meta is shown as ⌘ and Control as ⌃.
pragma Singleton
import QtQml
import QtCore

QtObject {
    id: root

    readonly property Settings store: Settings {
        location: StandardPaths.writableLocation(StandardPaths.ConfigLocation) + "/photon/ui.conf"
        category: "Keyboard"
        property bool appleSymbols: false
        property bool macShortcuts: false
    }
    readonly property bool appleSymbols: store.appleSymbols
    readonly property bool macShortcuts: store.macShortcuts

    // Pure function, so pages can preview a choice before it is saved.
    function formatShortcut(seq, symbols, mac) {
        if (!symbols || !seq)
            return seq
        const mods = {
            "Ctrl": mac ? "⌘" : "⌃",
            "Control": mac ? "⌘" : "⌃",
            "Meta": mac ? "❖" : "⌘",
            "Super": mac ? "❖" : "⌘",
            "Alt": "⌥",
            "Option": "⌥",
            "Shift": "⇧",
        }
        // macOS order: Control, Option, Shift, Command
        const order = ["⌃", "⌥", "⇧", "⌘", "❖"]
        const keys = {
            "Return": "↩", "Enter": "⌤", "Backspace": "⌫", "Del": "⌦", "Delete": "⌦",
            "Esc": "⎋", "Escape": "⎋", "Tab": "⇥", "Left": "←", "Right": "→", "Up": "↑",
            "Down": "↓", "PgUp": "⇞", "PgDown": "⇟", "Home": "↖", "End": "↘", "Space": "Space",
        }
        return seq.split(", ").map(chord => {
            const parts = chord.split("+").filter(p => p.length > 0)
            // "Ctrl++" means Ctrl and the plus key
            if (chord.endsWith("++"))
                parts.push("+")
            const found = []
            let key = ""
            for (const p of parts) {
                if (mods[p] !== undefined)
                    found.push(mods[p])
                else
                    key = keys[p] !== undefined ? keys[p] : p
            }
            found.sort((a, b) => order.indexOf(a) - order.indexOf(b))
            return found.join("") + key
        }).join(" ")
    }

    function shortcut(seq) {
        return formatShortcut(seq, appleSymbols, macShortcuts)
    }
}
