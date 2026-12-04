# photon-curtain-view: shows the power animations' scene (photon-theme's
# Curtain.qml, D-40) and asks KWin to keep it above the lock screen, which a
# plain QML runner cannot do. Started by photon-curtain.
find_package(Qt6 ${QT_MIN_VERSION} REQUIRED COMPONENTS GuiPrivate)
find_package(PkgConfig REQUIRED)
pkg_check_modules(WaylandClient REQUIRED IMPORTED_TARGET wayland-client)

add_executable(photon-curtain-view main.cpp)
target_link_libraries(photon-curtain-view PRIVATE Qt6::Core Qt6::Gui Qt6::GuiPrivate Qt6::Qml PkgConfig::WaylandClient)
install(TARGETS photon-curtain-view RUNTIME DESTINATION lib/photon)
install(FILES org.photon.curtain.desktop DESTINATION ${KDE_INSTALL_APPDIR})
