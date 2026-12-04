import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    property alias cfg_plate: plate.currentIndex
    property string cfg_face
    property alias cfg_seconds: seconds.checked
    property alias cfg_twelveHour: twelve.checked
    property alias cfg_place: place.text
    property alias cfg_otherZone: zone.text
    property alias cfg_otherLabel: zoneLabel.text

    Kirigami.FormLayout {
        QQC2.ComboBox {
            id: plate
            Kirigami.FormData.label: i18n("Plate:")
            model: [i18n("Lines only"), i18n("Veil (default)"), i18n("Solid")]
        }
        QQC2.ComboBox {
            Kirigami.FormData.label: i18n("Face:")
            model: [i18n("Figures"), i18n("Dial")]
            currentIndex: cfg_face === "dial" ? 1 : 0
            onActivated: index => cfg_face = index === 1 ? "dial" : "figures"
        }
        QQC2.CheckBox { id: seconds; text: i18n("Show seconds (the red mark)") }
        QQC2.CheckBox { id: twelve; text: i18n("12-hour time") }
        QQC2.TextField {
            id: place
            Kirigami.FormData.label: i18n("Place:")
            placeholderText: i18n("The time zone's city")
        }
        QQC2.TextField {
            id: zone
            Kirigami.FormData.label: i18n("Second time zone:")
            placeholderText: i18n("For example Asia/Tokyo")
        }
        QQC2.TextField {
            id: zoneLabel
            Kirigami.FormData.label: i18n("Its label:")
            placeholderText: i18n("For example Tokyo")
        }
    }
}
