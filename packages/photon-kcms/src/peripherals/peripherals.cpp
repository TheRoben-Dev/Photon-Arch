// kcm_photon_peripherals: a Photon page driven by its command-line tool (ToolKcm).
#include "toolkcm.h"

#include <KPluginFactory>

K_PLUGIN_CLASS_WITH_JSON(ToolKcm, "kcm_photon_peripherals.json")

#include "peripherals.moc"
