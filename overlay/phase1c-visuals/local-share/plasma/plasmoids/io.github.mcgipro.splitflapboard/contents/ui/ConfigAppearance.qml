import QtQuick.Controls as QQC
import org.kde.kcmutils as KCM
import org.kde.kirigami as Kirigami

KCM.SimpleKCM {
    property alias cfg_use24Hour: format.checked
    property alias cfg_showWeekday: weekday.checked
    property alias cfg_showDate: dateTile.checked
    property alias cfg_showSeconds: secondsTile.checked
    property alias cfg_animateTiles: animation.checked
    property alias cfg_colorTheme: theme.currentIndex

    Kirigami.FormLayout {
        QQC.ComboBox {
            id: theme
            Kirigami.FormData.label: i18n("Color theme")
            model: [
                i18n("Teal"),
                i18n("Amber"),
                i18n("Midnight"),
                i18n("Wallpaper Accent"),
                i18n("AMOLED Black"),
                i18n("Glass")
            ]
        }

        QQC.CheckBox {
            id: format
            text: i18n("Use 24-hour time")
        }

        QQC.CheckBox {
            id: weekday
            text: i18n("Show weekday heading")
        }

        QQC.CheckBox {
            id: dateTile
            text: i18n("Show date")
        }

        QQC.CheckBox {
            id: secondsTile
            text: i18n("Show seconds")
        }

        QQC.CheckBox {
            id: animation
            text: i18n("Animate tile changes")
        }
    }
}
