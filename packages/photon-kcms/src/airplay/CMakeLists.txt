kcmutils_add_qml_kcm(kcm_photon_airplay SOURCES airplaykcm.cpp airplaykcm.h)
target_link_libraries(kcm_photon_airplay PRIVATE Qt6::Core Qt6::DBus Qt6::Quick Qt6::Qml KF6::KCMUtilsQuick KF6::CoreAddons KF6::I18n)
