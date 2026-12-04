---
title: Control Center
eyebrow: System
summary: Every setting, KDE's and Photon's, in one window. Looking never asks for a password.
page: overview
code: PG-03
---

# Control Center

Control Center replaces KDE's System Settings. It holds every KDE settings page and all of Photon's own, grouped in one rail on the left, with search at the top and an overview to start from.

> [!TIP]
> Opening a page never asks for a password. Only a change that touches the whole system does, and then just once.

## Sections

| Section | Photon's pages in it |
|---|---|
| Updates | Updates and channel |
| Network | Home network, Tailscale |
| Devices and sound | Peripherals, plus KDE's keyboard, mouse, sound and display pages |
| AirPlay | Receive, send, speakers and devices |
| Apple devices | Magic Keyboard & Trackpad, iCloud, AirPods, iPad as a Display, AirDrop & File Sharing, Apple Music |
| Remote access | Remote access (SSH) |
| Gaming | Game Mode |
| Power | Idle Node, Wake-on-LAN, sleep |
| Apps and windows | Photon apps, default apps |
| Appearance | Looks, plus KDE's fonts and themes |
| System | Login, Graphics and drivers |
| About | About this computer, the system report |

## Open a page directly

Every page has an id, so it can be opened from a terminal, a script or a shortcut:

```sh
photon-control-center kcm_photon_looks     # one page
photon-control-center network              # one section
photon-control-center --list               # every page with its id
```

The launcher and KRunner find pages by meaning, too: "make the screen warmer" finds Night Light, "pair my headphones" finds Bluetooth.

## About this computer

The About page shows the computer as a spec card, rated common, holo, prism or ultra rare by how high-end the parts are. **Copy report** puts a plain-text system report on the clipboard: paste it with any bug report. In a terminal: `photon-specs --report`.

## Welcome

The setup that opens at the first login stays in the menu as **Welcome**. Run it again at any time, or open one step:

```sh
photon-welcome --step remote    # steam, music, peripherals, remote, computer
```
