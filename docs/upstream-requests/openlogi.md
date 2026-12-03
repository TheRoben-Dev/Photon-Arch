# OpenLogi: lock-key indicator takes keyboard focus on Wayland

Proposal for [AprilNEA/OpenLogi](https://github.com/AprilNEA/OpenLogi); Photon does not change OpenLogi's code (D-32, D-48).

**What happens.** On KDE Plasma 6 (KWin, Wayland), toggling Caps Lock or Num Lock on a Logitech keyboard shows "Caps Lock On" in the middle of the screen, and key presses go into that window instead of the app the user was typing in, until it closes or is clicked away.

**Why.** `crates/openlogi-overlay/src/lock_key.rs` opens the indicator with `WindowKind::PopUp` and `focus: false`. On Wayland that is an xdg toplevel; the compositor decides activation and KWin activates new toplevels, so `focus: false` has no effect. The low-battery notice already goes through `IndicatorBackend` (`platform.rs`) and uses layer shell on Wayland.

**Asked.** Open the lock-key indicator through `IndicatorBackend::current().windows(...)` like the notices, with keyboard interactivity none, so it can never take focus; keep the plain window only as the fallback where layer shell is refused.

**Photon meanwhile.** Photon shows lock keys itself (`photon-lockkeys`), turns OpenLogi's indicator off once, and has a KWin rule that keeps `openlogi-lock-key-osd` from taking focus.
