// kcm_photon_apps: a Photon page driven by its command-line tool (ToolKcm).
#include "toolkcm.h"

#include <KPluginFactory>

K_PLUGIN_CLASS_WITH_JSON(ToolKcm, "kcm_photon_apps.json")

#include "apps.moc"
