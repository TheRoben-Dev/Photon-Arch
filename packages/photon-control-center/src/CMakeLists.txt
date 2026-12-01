cmake_minimum_required(VERSION 3.22)
project(photon-control-center LANGUAGES CXX)

set(QT_MIN_VERSION 6.6.0)
set(KF_MIN_VERSION 6.0.0)
find_package(ECM ${KF_MIN_VERSION} REQUIRED NO_MODULE)
set(CMAKE_MODULE_PATH ${ECM_MODULE_PATH})

include(KDEInstallDirs)
include(KDECMakeSettings)
include(KDECompilerSettings NO_POLICY_SCOPE)

set(CMAKE_AUTOMOC ON)
set(CMAKE_AUTORCC ON)

find_package(Qt6 ${QT_MIN_VERSION} REQUIRED COMPONENTS Core Gui Widgets Qml Quick QuickWidgets)
find_package(KF6 ${KF_MIN_VERSION} REQUIRED COMPONENTS KCMUtils CoreAddons I18n DBusAddons)
add_definitions(-DTRANSLATION_DOMAIN=\"photon-control-center\")

add_executable(photon-control-center
    main.cpp
    catalog.cpp catalog.h
    window.cpp window.h
    runner.cpp runner.h
    resources.qrc)
target_link_libraries(photon-control-center PRIVATE
    Qt6::Core Qt6::Gui Qt6::Widgets Qt6::Qml Qt6::Quick Qt6::QuickWidgets
    KF6::KCMUtils KF6::CoreAddons KF6::I18n KF6::DBusAddons)

install(TARGETS photon-control-center ${KDE_INSTALL_TARGETS_DEFAULT_ARGS})
install(FILES org.photon.ControlCenter.desktop DESTINATION ${KDE_INSTALL_APPDIR})
install(FILES kde-categories.json DESTINATION ${KDE_INSTALL_DATADIR}/photon/control-center)
install(DIRECTORY sections DESTINATION ${KDE_INSTALL_DATADIR}/photon/control-center)
