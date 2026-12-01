// AirPlay page in System Settings (D-21), drawn with org.photon.ui.
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kcmutils as KCM
import org.photon.ui as P

KCM.SimpleKCM {
    id: page

    function serviceLevel(state, wanted) {
        if (!wanted) return "off"
        if (state === "active") return "ok"
        if (state === "activating" || state === "reloading") return "info"
        if (state === "failed") return "danger"
        return "warn"
    }
    function serviceText(state, wanted) {
        if (!wanted) return i18n("Off")
        if (state === "active") return i18n("Live")
        if (state === "failed") return i18n("Failed")
        if (state === "activating") return i18n("Starting")
        return i18n("Not running")
    }
    readonly property bool onHome: kcm.networks.length > 0 && kcm.networks.every(n => n.home)
    readonly property string networkNames: kcm.networks.map(n => n.name).join(", ")
    readonly property var realSpeakers: kcm.speakers.filter(sp => sp.group !== true)
    readonly property string shownName: kcm.name.length > 0 ? kcm.name : kcm.hostname

    background: Rectangle { color: P.Tokens.bg_0 }

    ColumnLayout {
        width: parent.width
        spacing: 16

        P.Hero {
            title: i18n("AirPlay")
            subtitle: i18n("Use this computer as a speaker and a screen for iPhone, iPad and Mac, and play to AirPlay speakers.")
            trailing: P.StatusPill {
                level: page.serviceLevel(kcm.audioState, kcm.audio) === "ok" || page.serviceLevel(kcm.screenState, kcm.screen) === "ok" ? "ok" : "off"
                text: level === "ok" ? i18n("Visible as %1", page.shownName) : i18n("Not visible")
            }
        }

        QQC2.Label {
            visible: kcm.error.length > 0
            text: kcm.error
            color: P.Tokens.danger
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
        }

        P.Panel {
            title: i18n("Now playing")
            accent: P.Tokens.secondary
            active: true
            visible: kcm.playing
            P.SettingRow {
                label: kcm.playingTitle.length > 0
                       ? (kcm.playingArtist.length > 0 ? i18n("%1 by %2", kcm.playingTitle, kcm.playingArtist) : kcm.playingTitle)
                       : i18n("Audio is playing")
                hint: kcm.playingFrom.length > 0 ? i18n("From %1", kcm.playingFrom) : i18n("From an Apple device")
                P.PhotonButton { text: i18n("Disconnect"); onClicked: kcm.disconnectAudio() }
            }
        }

        P.Panel {
            title: i18n("Name")
            P.SettingRow {
                label: i18n("Shown on Apple devices")
                hint: kcm.nameValid ? i18n("Leave empty to use this computer's name, %1. Screen mirroring appears as \"%2 Screen\".", kcm.hostname, page.shownName)
                                    : i18n("Up to 50 characters, without quotes, backslashes or semicolons.")
                QQC2.TextField {
                    text: kcm.name
                    placeholderText: kcm.hostname
                    maximumLength: 50
                    Layout.preferredWidth: 260
                    onTextEdited: kcm.name = text
                }
            }
        }

        P.Panel {
            title: i18n("Home network")
            active: page.onHome
            P.SettingRow {
                label: kcm.networks.length === 0 ? i18n("Not connected to a network")
                       : i18n("This is my home network")
                hint: kcm.networks.length === 0 ? ""
                      : page.onHome ? i18n("Apple devices on %1 can find and use this computer. Elsewhere, AirPlay stays closed.", page.networkNames)
                                    : i18n("AirPlay is closed on %1. Turn this on only for your own network, not a café or hotel.", page.networkNames)
                P.StatusPill {
                    visible: kcm.networks.length > 0
                    level: page.onHome ? "ok" : "warn"
                    text: page.onHome ? i18n("Open") : i18n("Closed")
                }
                QQC2.Switch {
                    visible: kcm.networks.length > 0
                    checked: page.onHome
                    onToggled: kcm.setHomeNetwork(checked)
                }
            }
        }

        P.Panel {
            title: i18n("Receive audio")
            active: kcm.audio
            P.SettingRow {
                label: i18n("Appear as an AirPlay 2 speaker")
                hint: i18n("Sound plays through this computer's current output. Several Apple devices can group it with other speakers.")
                P.StatusPill { level: page.serviceLevel(kcm.audioState, kcm.audio); text: page.serviceText(kcm.audioState, kcm.audio) }
                QQC2.Switch { checked: kcm.audio; onToggled: kcm.audio = checked }
            }
            P.SettingRow {
                enabled: kcm.audio
                label: i18n("Play through")
                hint: i18n("Where audio from Apple devices comes out. The default follows the volume menu.")
                QQC2.ComboBox {
                    id: outputBox
                    Layout.preferredWidth: 260
                    textRole: "description"
                    valueRole: "name"
                    model: {
                        let m = [{ name: "", description: i18n("Default output") }]
                        let known = false
                        for (const o of kcm.outputs) { m.push(o); if (o.name === kcm.audioOutput) known = true }
                        if (kcm.audioOutput.length > 0 && !known)
                            m.push({ name: kcm.audioOutput, description: i18n("%1 (not connected)", kcm.audioOutput) })
                        return m
                    }
                    Component.onCompleted: currentIndex = indexOfValue(kcm.audioOutput)
                    onModelChanged: currentIndex = indexOfValue(kcm.audioOutput)
                    Connections { target: kcm; function onChanged() { outputBox.currentIndex = outputBox.indexOfValue(kcm.audioOutput) } }
                    onActivated: kcm.audioOutput = currentValue
                }
            }
            P.SettingRow {
                enabled: kcm.audio
                label: i18n("Classic AirPlay")
                hint: kcm.classicAudio ? i18n("Pause, skip and the progress bar in the media player reach the iPhone. This computer does not group with HomePods or show in the Home app.")
                                       : i18n("AirPlay 2: groups with HomePods and shows in the Home app, but the media player here cannot pause or skip, and shows no progress.")
                QQC2.Switch { checked: kcm.classicAudio; onToggled: kcm.classicAudio = checked }
            }
            P.SettingRow {
                enabled: kcm.audio
                label: i18n("Let the Apple device control the volume")
                hint: kcm.fixedVolume ? i18n("Audio always plays at full volume. Turn it down here, not on the phone.")
                                      : i18n("The volume buttons on the iPhone or iPad set this computer's volume.")
                QQC2.Switch { checked: !kcm.fixedVolume; onToggled: kcm.fixedVolume = !checked }
            }
            P.SettingRow {
                enabled: kcm.audio
                label: i18n("Sync offset")
                hint: i18n("Plays audio earlier (negative) or later so it lines up with other speakers in the room, or with a TV's picture.")
                QQC2.SpinBox {
                    from: -1000; to: 1000; stepSize: 10
                    editable: true
                    value: kcm.offsetMs
                    textFromValue: function(v) { return i18n("%1 ms", v) }
                    valueFromText: function(t) { return parseInt(t) || 0 }
                    font.family: P.Tokens.fontMono
                    onValueModified: kcm.offsetMs = value
                }
            }
        }

        P.Panel {
            title: i18n("Screen mirroring")
            active: kcm.screen
            P.SettingRow {
                label: i18n("Receive screen mirroring")
                hint: i18n("Appears as \"%1 Screen\" in Screen Mirroring.", page.shownName)
                P.StatusPill { level: page.serviceLevel(kcm.screenState, kcm.screen); text: page.serviceText(kcm.screenState, kcm.screen) }
                QQC2.Switch { checked: kcm.screen; onToggled: kcm.screen = checked }
            }
            P.SettingRow {
                enabled: kcm.screen
                label: i18n("Mirror full screen")
                hint: kcm.fullscreen ? i18n("A mirrored device fills the whole screen.")
                                     : i18n("A mirrored device opens in a window you can move and resize.")
                QQC2.Switch { checked: kcm.fullscreen; onToggled: kcm.fullscreen = checked }
            }
            P.SettingRow {
                enabled: kcm.screen
                label: i18n("Quality")
                hint: i18n("The most the device is asked to send. Auto matches this screen; lower it on a slow network.")
                QQC2.ComboBox {
                    id: resBox
                    textRole: "text"
                    valueRole: "value"
                    model: [
                        { value: "auto", text: i18n("Auto") },
                        { value: "1080p", text: "1080p" },
                        { value: "1440p", text: "1440p" },
                        { value: "2160p", text: "4K" }
                    ]
                    Component.onCompleted: currentIndex = indexOfValue(kcm.screenResolution)
                    Connections { target: kcm; function onChanged() { resBox.currentIndex = resBox.indexOfValue(kcm.screenResolution) } }
                    onActivated: kcm.screenResolution = currentValue
                }
                QQC2.ComboBox {
                    id: fpsBox
                    textRole: "text"
                    valueRole: "value"
                    model: [ { value: 60, text: i18n("60 fps") }, { value: 30, text: i18n("30 fps") } ]
                    Component.onCompleted: currentIndex = indexOfValue(kcm.screenFps)
                    Connections { target: kcm; function onChanged() { fpsBox.currentIndex = fpsBox.indexOfValue(kcm.screenFps) } }
                    onActivated: kcm.screenFps = currentValue
                }
            }
            P.SettingRow {
                enabled: kcm.screen
                label: i18n("A new device can take over")
                hint: kcm.screenTakeover ? i18n("Starting to mirror from another device replaces the one mirroring now.")
                                         : i18n("Another device has to wait until the one mirroring now stops.")
                QQC2.Switch { checked: kcm.screenTakeover; onToggled: kcm.screenTakeover = checked }
            }
            P.SettingRow {
                enabled: kcm.screen
                label: i18n("PIN for new devices")
                hint: kcm.pinValid ? i18n("Devices that mirrored before connect straight away. A new device enters this PIN once. Type your own, or clear it to go back to the one made for this computer.")
                                   : i18n("The PIN must be four digits.")
                QQC2.TextField {
                    // Shows the PIN in use; typing sets your own, clearing it goes back to the made one.
                    text: kcm.pin.length > 0 ? kcm.pin : kcm.effectivePin
                    placeholderText: kcm.effectivePin
                    color: P.Tokens.primary
                    font.pixelSize: P.Tokens.fsLg
                    maximumLength: 4
                    inputMethodHints: Qt.ImhDigitsOnly
                    validator: RegularExpressionValidator { regularExpression: /[0-9]{0,4}/ }
                    font.family: P.Tokens.fontMono
                    Layout.preferredWidth: 90
                    onTextEdited: kcm.pin = text
                }
            }
            P.SettingRow {
                visible: kcm.screenPairedDevices > 0
                label: i18np("%1 device can mirror without the PIN", "%1 devices can mirror without the PIN", kcm.screenPairedDevices)
                hint: i18n("Forget them to make every device enter the PIN again.")
                P.PhotonButton { text: i18n("Forget"); onClicked: kcm.forgetScreenDevices() }
            }
        }

        P.Panel {
            title: i18n("Play to AirPlay speakers")
            active: kcm.send
            P.SettingRow {
                label: i18n("Play on this computer")
                hint: i18n("Sends all sound back to this computer's own output, even if a speaker hangs or has gone away.")
                P.PhotonButton { text: i18n("Play on this computer"); onClicked: kcm.playLocal() }
            }
            P.SettingRow {
                label: i18n("Show AirPlay speakers as sound outputs")
                hint: i18n("Speakers on the network appear in the volume menu next to this computer's own outputs.")
                QQC2.Switch { checked: kcm.send; onToggled: kcm.send = checked }
            }
            P.SectionLabel {
                visible: kcm.send
                slashes: false
                text: page.realSpeakers.length > 0 ? i18np("%1 speaker found", "%1 speakers found", page.realSpeakers.length) : i18n("No speakers found yet")
            }
            Repeater {
                model: kcm.send ? kcm.speakers : []
                delegate: RowLayout {
                    id: spk
                    required property var modelData
                    readonly property bool isGroup: modelData.group === true
                    Layout.fillWidth: true
                    spacing: 12
                    Rectangle {
                        width: 8; height: 8; radius: 4
                        color: spk.modelData["default"] ? P.Tokens.primary : P.Tokens.line
                    }
                    ColumnLayout {
                        spacing: 0
                        Layout.preferredWidth: 190
                        QQC2.Label {
                            text: spk.modelData.description
                            color: P.Tokens.text_0
                            font.weight: spk.isGroup ? Font.DemiBold : Font.Normal
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }
                        QQC2.Label {
                            text: spk.modelData["default"] ? i18n("Playing here") : (spk.isGroup ? i18n("All speakers in the group") : "")
                            visible: text.length > 0
                            color: spk.modelData["default"] ? P.Tokens.primary : P.Tokens.text_1
                            font.pixelSize: P.Tokens.fsSm
                        }
                    }
                    QQC2.Slider {
                        Layout.fillWidth: true
                        Layout.minimumWidth: 120
                        from: 0; to: 100; stepSize: 1
                        value: spk.modelData.volume
                        // Only send when the user lets go, not for every step.
                        onPressedChanged: if (!pressed) kcm.setSpeakerVolume(spk.modelData.name, Math.round(value))
                        onMoved: if (!pressed) kcm.setSpeakerVolume(spk.modelData.name, Math.round(value))
                    }
                    QQC2.Label {
                        text: i18n("%1%", spk.modelData.volume)
                        font.family: P.Tokens.fontMono
                        color: P.Tokens.text_1
                        Layout.preferredWidth: 44
                    }
                    // Kept in place (just hidden) on the group row so the sliders line up.
                    RowLayout {
                        spacing: 2
                        opacity: spk.isGroup ? 0 : 1
                        enabled: !spk.isGroup
                        QQC2.CheckBox {
                            id: inGroup
                            checked: kcm.sendGroup.indexOf(spk.modelData.description) >= 0
                            onToggled: kcm.setInGroup(spk.modelData.description, checked)
                        }
                        QQC2.Label {
                            text: i18n("Group")
                            color: P.Tokens.text_1
                            MouseArea { anchors.fill: parent; onClicked: inGroup.toggle(), inGroup.toggled() }
                        }
                    }
                    P.PhotonButton {
                        text: i18n("Play here")
                        enabled: !spk.modelData["default"]
                        onClicked: kcm.playOn(spk.modelData.name)
                    }
                }
            }
            P.SettingRow {
                visible: kcm.send
                label: i18n("Speaker group")
                hint: kcm.sendGroup.length > 1
                      ? i18n("%1 play together as \"AirPlay group\" in the volume menu. Apply to update it.", kcm.sendGroup.join(", "))
                      : i18n("Tick Group on two or more speakers to play to them together, for example the kitchen and the living room.")
            }
            P.SettingRow {
                visible: kcm.send
                label: i18n("Favourite speaker")
                hint: i18n("Sound switches to it by itself when it turns on, like headphones do. If it is in the group, the whole group plays.")
                QQC2.ComboBox {
                    id: favBox
                    Layout.preferredWidth: 220
                    model: {
                        let m = [i18n("None")]
                        for (const sp of page.realSpeakers) m.push(sp.description)
                        if (kcm.sendFavourite.length > 0 && m.indexOf(kcm.sendFavourite) < 0) m.push(kcm.sendFavourite)
                        return m
                    }
                    function sync() { currentIndex = kcm.sendFavourite.length > 0 ? Math.max(0, model.indexOf(kcm.sendFavourite)) : 0 }
                    Component.onCompleted: sync()
                    onModelChanged: sync()
                    Connections { target: kcm; function onChanged() { favBox.sync() } }
                    onActivated: kcm.sendFavourite = currentIndex === 0 ? "" : currentText
                }
            }
        }

        P.Panel {
            title: i18n("Behind the scenes")
            GridLayout {
                columns: 2
                columnSpacing: 16
                rowSpacing: 8
                QQC2.Label { text: i18n("Network discovery (Avahi)"); color: P.Tokens.text_1 }
                P.StatusPill { level: kcm.avahiState === "active" ? "ok" : "danger"; text: kcm.avahiState || "?" }
                QQC2.Label { text: i18n("AirPlay 2 timing (nqptp)"); color: P.Tokens.text_1 }
                P.StatusPill { level: kcm.nqptpState === "active" ? "ok" : "warn"; text: kcm.nqptpState || "?" }
                QQC2.Label { text: i18n("Firewall"); color: P.Tokens.text_1 }
                P.StatusPill { level: kcm.firewall ? "ok" : "warn"; text: kcm.firewall ? i18n("Open on home networks only") : i18n("Not set up yet") }
                QQC2.Label { text: i18n("Screen mirroring ports"); color: P.Tokens.text_1 }
                QQC2.Label { text: kcm.screenPorts; font.family: P.Tokens.fontMono; color: P.Tokens.text_0 }
            }
        }
    }
}
