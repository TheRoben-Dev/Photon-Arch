cmake_minimum_required(VERSION 3.22)
project(photon-kcms LANGUAGES CXX)

set(QT_MIN_VERSION 6.6.0)
set(KF_MIN_VERSION 6.0.0)
find_package(ECM ${KF_MIN_VERSION} REQUIRED NO_MODULE)
set(CMAKE_MODULE_PATH ${ECM_MODULE_PATH})

include(KDEInstallDirs)
include(KDECMakeSettings)
include(KDECompilerSettings NO_POLICY_SCOPE)

find_package(Qt6 ${QT_MIN_VERSION} REQUIRED COMPONENTS Core Gui Quick Qml DBus)
find_package(KF6 ${KF_MIN_VERSION} REQUIRED COMPONENTS KCMUtils CoreAddons I18n)
add_definitions(-DTRANSLATION_DOMAIN=\"photon-kcms\")

add_subdirectory(airplay)
add_subdirectory(common)
add_subdirectory(updates)
add_subdirectory(remote)
add_subdirectory(gaming)
add_subdirectory(power)
add_subdirectory(about)
add_subdirectory(peripherals)
