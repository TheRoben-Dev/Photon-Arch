import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    property alias cfg_plate: plate.currentIndex
    property alias cfg_gpu: gpu.value

    Kirigami.FormLayout {
        QQC2.ComboBox {
            id: plate
            Kirigami.FormData.label: i18n("Plate:")
            model: [i18n("Lines only"), i18n("Veil (default)"), i18n("Solid")]
        }
        QQC2.SpinBox {
            id: gpu
            Kirigami.FormData.label: i18n("Graphics card:")
            from: -1; to: 3
            textFromValue: v => v < 0 ? i18n("Automatic") : i18n("GPU %1", v)
            valueFromText: t => t === i18n("Automatic") ? -1 : parseInt(t.replace(/\D/g, ""))
        }
    }
}
