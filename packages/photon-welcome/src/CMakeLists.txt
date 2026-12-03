cmake_minimum_required(VERSION 3.22)
project(photon-welcome LANGUAGES CXX)

set(QT_MIN_VERSION 6.6.0)
set(KF_MIN_VERSION 6.0.0)
find_package(ECM ${KF_MIN_VERSION} REQUIRED NO_MODULE)
set(CMAKE_MODULE_PATH ${ECM_MODULE_PATH})

include(KDEInstallDirs)
include(KDECMakeSettings)
include(KDECompilerSettings NO_POLICY_SCOPE)

set(CMAKE_AUTOMOC ON)
set(CMAKE_AUTORCC ON)

find_package(Qt6 ${QT_MIN_VERSION} REQUIRED COMPONENTS Core Gui Widgets Qml Quick)
find_package(KF6 ${KF_MIN_VERSION} REQUIRED COMPONENTS DBusAddons)

add_executable(photon-welcome main.cpp runner.cpp runner.h resources.qrc)
target_link_libraries(photon-welcome PRIVATE Qt6::Core Qt6::Gui Qt6::Widgets Qt6::Qml Qt6::Quick KF6::DBusAddons)

install(TARGETS photon-welcome ${KDE_INSTALL_TARGETS_DEFAULT_ARGS})
install(FILES org.photon.Welcome.desktop DESTINATION ${KDE_INSTALL_APPDIR})
