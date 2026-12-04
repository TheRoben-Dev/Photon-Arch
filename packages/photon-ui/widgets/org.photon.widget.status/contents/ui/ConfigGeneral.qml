import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    property alias cfg_plate: plate.currentIndex

    Kirigami.FormLayout {
        QQC2.ComboBox {
            id: plate
            Kirigami.FormData.label: i18n("Plate:")
            model: [i18n("Lines only"), i18n("Veil (default)"), i18n("Solid")]
        }
    }
}
