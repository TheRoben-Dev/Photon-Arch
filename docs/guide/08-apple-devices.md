---
title: AirPlay and Apple devices
eyebrow: Connect
summary: Be an AirPlay speaker and screen, send sound to HomePods, and get the most out of AirPods, a Magic Keyboard, iCloud and an iPad.
page: kcm_photon_airplay
code: PG-08
---

# AirPlay and Apple devices

## AirPlay, both ways

- **Receive.** The computer shows up twice in the AirPlay menu of an iPhone, iPad or Mac: `<name>` is a speaker, `<name> Screen` is a mirroring target. Mirroring opens in a window.
- **Send.** AirPlay speakers, HomePods and Macs on the network appear as outputs in Plasma's volume menu. **Play on this computer** brings the sound back.
- **New devices** are asked once for the PIN shown on **Control Center → AirPlay**. Devices that connected before are let in. **Forget** asks again.
- **Classic AirPlay mode** on the same page brings back pause, skip and the progress bar in the media player, at the cost of AirPlay 2 grouping with HomePods and the Home app.

AirPlay only opens on a network you marked as [home](07-network-remote.md).

```sh
photon-airplay status
```

## Apple devices

Everything else is under **Control Center → Apple devices**. When something misbehaves, include the output of `photon-apple status --json` in your report.

### Magic Keyboard, Trackpad and Mouse

- Battery levels, the F-key mode, the ⌥/⌘ swap and the ISO fix for Swedish keyboards (the `<` and `§` keys).
- **Apple trackpad defaults:** tap to click, natural scrolling, two-finger right-click.
- **Mac-style shortcuts:** ⌘C, ⌘V, ⌘Tab, ⌘Space and friends, system-wide.
- **Apple key symbols:** ⌘ ⌥ ⌃ ⇧ instead of key names in menus and tooltips, after the next login.

### iCloud

1. **Calendars and contacts:** connect with your Apple ID and an [app-specific password](https://account.apple.com). They show in Merkuro and the panel's calendar.
2. **iCloud Drive and Photos:** sign in on the page and type the 2FA code shown on your Apple device. Drive and Photos (read-only) open in Dolphin under `~/iCloud`.

> [!NOTE]
> Apple's sign-in for Drive and Photos lasts 30 days. Photon reminds you before it runs out; sign in again on the same page.

### AirPods

Pair the AirPods in Bluetooth, then turn on **Battery for each AirPod and the case, ear detection, noise control** (it installs LibrePods the first time) for the battery of each bud and the case, ear detection that pauses playback, and noise-control modes.

### iPad as a second screen

Pick your iPad model and press **Turn on**. On the iPad, connect from a VNC app (for example RealVNC Viewer) to the address and password the page shows. Stop it to remove the screen and close the port again. Home network only.

### AirDrop and LocalSend

**LocalSend** is the everyday way to send files both ways with an iPhone: install it from the page and use the LocalSend app on the phone. Real AirDrop receiving is experimental and needs a second Wi-Fi adapter that can do it (a carl9170 USB stick); the page tells you whether yours can. The MediaTek MT7922 can't.

### Apple Music

Install **Cider** (paid) or **Sidra** (free) from the Apple Music page in one click.
