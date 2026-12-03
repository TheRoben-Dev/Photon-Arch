// About this computer (Control Center page). The page itself is
// AboutPage.qml; this wraps it for KCMUtils and follows Plasma's
// animation setting (animations off: the card and logo hold still).
import QtQuick
import org.kde.kcmutils as KCM
import org.kde.kirigami as Kirigami
import org.photon.ui as P

KCM.SimpleKCM {
    background: Rectangle { color: P.Tokens.bg_0 }

    AboutPage {
        width: parent.width
        reduceMotion: Kirigami.Units.longDuration < 2
    }
}
