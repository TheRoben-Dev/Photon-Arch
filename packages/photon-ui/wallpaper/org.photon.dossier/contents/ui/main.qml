// The lock screen's wallpaper: Photon's dossier plate (Lock.qml). Plasma's own
// lock screen draws the password field over it when a key is pressed;
// kscreenlockerrc turns its clock off so this plate's clock is the only one.
import QtQuick
import org.kde.plasma.plasmoid
import org.kde.coreaddons as KCoreAddons

WallpaperItem {
    id: wallpaper
    KCoreAddons.KUser { id: kuser }
    Lock {
        anchors.fill: parent
        userName: kuser.fullName || kuser.loginName
        login: kuser.loginName
        host: kuser.host
    }
}
