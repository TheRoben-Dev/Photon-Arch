// kcm_photon_login: a Photon page driven by its command-line tools (ToolKcm).
#include "toolkcm.h"

#include <KPluginFactory>

K_PLUGIN_CLASS_WITH_JSON(ToolKcm, "kcm_photon_login.json")

#include "login.moc"
