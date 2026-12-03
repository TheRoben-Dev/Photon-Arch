// kcm_photon_updates: a Photon page driven by its command-line tool (ToolKcm).
#include "toolkcm.h"

#include <KPluginFactory>

K_PLUGIN_CLASS_WITH_JSON(ToolKcm, "kcm_photon_updates.json")

#include "updates.moc"
