# Shared base for Photon pages driven by a command-line tool (ToolKcm).
add_library(photon_toolkcm STATIC toolkcm.cpp toolkcm.h)
set_target_properties(photon_toolkcm PROPERTIES POSITION_INDEPENDENT_CODE ON)
target_include_directories(photon_toolkcm PUBLIC ${CMAKE_CURRENT_SOURCE_DIR})
target_link_libraries(photon_toolkcm PUBLIC Qt6::Core Qt6::Gui Qt6::Quick Qt6::Qml KF6::KCMUtilsQuick KF6::CoreAddons)

# photon_tool_kcm(<name> <section> ) : a page in <name>/ with <name>.cpp,
# kcm_photon_<name>.json and ui/main.qml.
function(photon_tool_kcm name)
    kcmutils_add_qml_kcm(kcm_photon_${name} SOURCES ${name}.cpp)
    target_link_libraries(kcm_photon_${name} PRIVATE photon_toolkcm KF6::I18n)
endfunction()
