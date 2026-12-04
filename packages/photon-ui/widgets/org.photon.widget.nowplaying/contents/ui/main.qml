/*
    SPDX-FileCopyrightText: 2026 Photon Orchestrator
    SPDX-License-Identifier: GPL-3.0-or-later
*/
// Photon Now Playing: org.photon.desk's PlayerFace fed by Plasma's own MPRIS
// model (the one the Media Player applet uses), so it follows the same
// "current player" as the panel and the lock screen.
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.private.mpris as Mpris
import org.photon.desk as D

PlasmoidItem {
    id: root
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation

    Mpris.Mpris2Model { id: mpris }
    readonly property var player: mpris.currentPlayer
    readonly property bool playing: player ? player.playbackStatus === Mpris.PlaybackStatus.Playing : false
    readonly property bool stopped: !player || player.playbackStatus === Mpris.PlaybackStatus.Stopped

    // MPRIS times are microseconds; the position is only pushed on seeks, so
    // ask for it once a second while playing.
    Timer {
        interval: 1000; repeat: true
        running: root.playing
        onTriggered: root.player && root.player.updatePosition()
    }

    toolTipMainText: player && player.track ? player.track : i18n("Nothing playing")
    toolTipSubText: player ? player.artist : ""

    D.LookWatch {}

    fullRepresentation: D.PlayerFace {
        Layout.preferredWidth: 540
        Layout.preferredHeight: 228
        Layout.minimumWidth: 320
        Layout.minimumHeight: 135
        fill: Plasmoid.configuration.plate
        player: root.player ? root.player.identity : ""
        track: root.stopped || !root.player ? "" : root.player.track
        artist: root.player ? root.player.artist : ""
        album: root.player ? root.player.album : ""
        art: root.player ? root.player.artUrl : ""
        position: root.player ? root.player.position / 1000 : 0
        length: root.player ? root.player.length / 1000 : 0
        playing: root.playing
        canPrevious: !!root.player && root.player.canGoPrevious
        canNext: !!root.player && root.player.canGoNext
        canPlayPause: !!root.player && (root.player.canPlay || root.player.canPause)
        canSeek: !!root.player && root.player.canSeek
        onPrevious: root.player.Previous()
        onNext: root.player.Next()
        onPlayPause: root.player.PlayPause()
        onSeek: ms => { root.player.position = Math.round(ms * 1000) }
        onRaise: if (root.player && root.player.canRaise) root.player.Raise()
    }
}
