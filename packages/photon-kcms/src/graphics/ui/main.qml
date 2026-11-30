// Graphics and drivers (D-19, M8): each graphics card with the driver the
// kernel uses for it, Photon's NVIDIA package, and Secure Boot's state.
// Read-only: setting up Secure Boot enrolls keys into the firmware, so it
// stays a deliberate command (sudo photon-secureboot setup).
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kcmutils as KCM
import org.photon.ui as P

KCM.SimpleKCM {
    id: page

    function out(key) { const r = kcm.results[key]; return r && r.ok ? r.out : "" }

    // lspci -k: a device line, then indented "Kernel driver in use:" lines.
    readonly property var gpus: {
        const list = []
        let cur = null
        for (const line of out("lspci").split("\n")) {
            if (/^\S/.test(line)) {
                cur = null
                const m = line.match(/^\S+\s+(VGA compatible controller|3D controller|Display controller):\s*(.*)$/)
                if (m) { cur = { name: m[2], driver: "" }; list.push(cur) }
            } else if (cur) {
                const d = line.match(/Kernel driver in use:\s*(\S+)/)
                if (d) cur.driver = d[1]
            }
        }
        return list
    }
    readonly property bool hasNvidia: gpus.some(g => /NVIDIA/i.test(g.name))
    readonly property string nvidiaPkg: out("nvpkg").trim()
    readonly property var sb: {
        const o = {}
        for (const line of out("sb").split("\n")) {
            const m = line.match(/^([a-z ]+):\s+(.*)$/)
            if (m) o[m[1].trim()] = m[2].trim()
        }
        return o
    }
    readonly property string vulkan: out("vk").split("\n").filter(l => /deviceName/.test(l)).map(l => l.replace(/^.*deviceName\s*=\s*/, "")).join(", ")

    function driverHint(d) {
        if (d === "nvidia") return i18n("NVIDIA's driver (open kernel modules), installed by Photon.")
        if (d === "nouveau") return i18n("The open nouveau driver. On GTX 16xx, RTX 20xx and newer cards Photon's NVIDIA driver works better: install photon-nvidia.")
        if (d === "amdgpu") return i18n("AMD's open driver, part of the kernel.")
        if (d === "i915" || d === "xe") return i18n("Intel's open driver, part of the kernel.")
        if (!d) return i18n("No driver is in use for this card.")
        return ""
    }

    Component.onCompleted: {
        kcm.run("lspci", ["lspci", "-k"])
        kcm.run("nvpkg", ["pacman", "-Q", "photon-nvidia"])
        kcm.run("sb", ["photon-secureboot", "status"])
        kcm.run("vk", ["vulkaninfo", "--summary"])
    }

    background: Rectangle { color: P.Tokens.bg_0 }

    ColumnLayout {
        width: parent.width
        spacing: 16

        P.Hero {
            title: i18n("Graphics and drivers")
            subtitle: i18n("The graphics cards in this computer and the driver each one uses.")
        }

        P.Panel {
            title: i18n("Graphics cards")
            QQC2.Label {
                visible: !!kcm.results.lspci && page.gpus.length === 0
                text: i18n("No graphics card found (lspci is needed: pciutils).")
                color: P.Tokens.text_1
            }
            Repeater {
                model: page.gpus
                delegate: P.SettingRow {
                    required property var modelData
                    label: modelData.name
                    hint: page.driverHint(modelData.driver)
                    P.StatusPill {
                        level: modelData.driver === "nouveau" ? "warn" : modelData.driver ? "ok" : "off"
                        text: modelData.driver || i18n("none")
                    }
                }
            }
            P.SettingRow {
                visible: page.hasNvidia
                label: i18n("Photon's NVIDIA driver")
                hint: page.nvidiaPkg ? page.nvidiaPkg : i18n("Not installed. Install it with: sudo pacman -S photon-nvidia, then restart.")
                P.StatusPill { level: page.nvidiaPkg ? "ok" : "warn"; text: page.nvidiaPkg ? i18n("Installed") : i18n("Missing") }
            }
            P.SettingRow {
                visible: page.vulkan.length > 0
                label: i18n("Vulkan")
                hint: page.vulkan
            }
        }

        P.Panel {
            title: i18n("Secure Boot")
            visible: !!kcm.results.sb && kcm.results.sb.ok
            P.SettingRow {
                label: i18n("Secure Boot")
                hint: page.sb["firmware"] ? page.sb["firmware"]
                      : page.sb["secure boot"] === "on" ? i18n("On: the firmware only starts a boot loader signed with this computer's keys.")
                      : i18n("Off. To turn it on with this computer's own keys: put the firmware in setup mode, run \"sudo photon-secureboot setup\", then switch Secure Boot on in the firmware.")
                P.StatusPill { level: page.sb["secure boot"] === "on" ? "ok" : "off"; text: page.sb["secure boot"] || i18n("unknown") }
            }
            Repeater {
                model: ["own keys", "boot loader", "config"]
                delegate: P.SettingRow {
                    required property string modelData
                    visible: !!page.sb[modelData]
                    label: modelData === "own keys" ? i18n("This computer's keys") : modelData === "boot loader" ? i18n("Boot loader") : i18n("Boot menu")
                    hint: page.sb[modelData] || ""
                }
            }
        }
    }
}
