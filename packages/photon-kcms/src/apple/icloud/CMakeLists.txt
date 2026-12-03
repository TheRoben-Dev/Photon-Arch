kcmutils_add_qml_kcm(kcm_photon_apple_icloud SOURCES icloudkcm.cpp icloudkcm.h)
target_link_libraries(kcm_photon_apple_icloud PRIVATE Qt6::Core Qt6::Gui Qt6::Quick Qt6::Qml KF6::KCMUtilsQuick KF6::CoreAddons KF6::I18n)
