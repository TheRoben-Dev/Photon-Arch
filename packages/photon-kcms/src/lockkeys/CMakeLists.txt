# photon-lockkeys: Photon's Caps Lock and Num Lock indicator, a no-focus
# layer-shell strip (see main.cpp). Started by photon-lockkeys.service.
find_package(KF6 ${KF_MIN_VERSION} REQUIRED COMPONENTS GuiAddons Config)
find_package(LayerShellQt REQUIRED)

add_executable(photon-lockkeys main.cpp)
target_link_libraries(photon-lockkeys PRIVATE Qt6::Core Qt6::Gui Qt6::Qml KF6::GuiAddons KF6::ConfigCore LayerShellQt::Interface)
install(TARGETS photon-lockkeys RUNTIME DESTINATION lib/photon)
install(PROGRAMS photon-lockkeys-openlogi DESTINATION lib/photon)
install(FILES LockKeys.qml DESTINATION ${KDE_INSTALL_DATADIR}/photon/lockkeys)
install(FILES org.photon.lockkeys.desktop DESTINATION ${KDE_INSTALL_APPDIR})
install(FILES photon-lockkeys.service DESTINATION lib/systemd/user)
install(CODE "file(MAKE_DIRECTORY \"\$ENV{DESTDIR}${CMAKE_INSTALL_PREFIX}/lib/systemd/user/plasma-workspace.target.wants\")
file(CREATE_LINK ../photon-lockkeys.service \"\$ENV{DESTDIR}${CMAKE_INSTALL_PREFIX}/lib/systemd/user/plasma-workspace.target.wants/photon-lockkeys.service\" SYMBOLIC)")
