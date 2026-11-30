-- Photon Orchestrator: "photon-gamemode hdr" is off.
-- Steam turns HDR on through gamescope for every HDR-capable screen and does
-- not look at STEAM_GAMESCOPE_HDR_SUPPORTED for that. The one thing that
-- stops it is gamescope not offering HDR, so this entry matches any display
-- that has no profile of its own (those return 5000) and says: no HDR.
-- photon-gamemode-session links this file into ~/.config/gamescope/scripts
-- while HDR is off.
gamescope.config.known_displays.photon_sdr = {
    pretty_name = "Photon: HDR off",
    hdr = { supported = false, force_enabled = false, eotf = gamescope.eotf.gamma22 },
    matches = function(display) return 1 end
}
