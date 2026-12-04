---
title: Looks
eyebrow: Desktop
summary: One switch changes the colours, window frames, icons, terminal and wallpaper together, live. Plus Photon's desktop widgets.
page: kcm_photon_looks
code: PG-06
---

# Looks

A Look is Photon's whole appearance in one choice. Changing it recolours windows, controls in apps, the panel, icons and folders, the terminal, Photon's wallpaper and Photon's own apps, at once and without logging out.

Open **Control Center → Appearance → Looks**.

## The five Looks

| Look | Character |
|---|---|
| **Dossier** | The default. Warm black, white type, red as the only accent |
| **Graphite** | Cool grey |
| **Blackout** | Pure black, made for OLED screens |
| **Paper** | Light: ink on paper |
| **Mono** | No red at all |

> [!NOTE]
> Photon's own apps (Control Center, Welcome, this guide) take a new Look when they next open. The launcher follows it right away.

## Panel, folders and motion

The same page sets:

- **Panel style:** top bar, rail, island or classic.
- **Folder style:** graphite (default), red tab, outline or light. Used in Dolphin, file dialogs and on the desktop.
- **Motion:** full, reduced (half as much) or off.

Made a change you don't like? Press **Undo**, or Ctrl+Z on the page.

## Desktop widgets

Photon has four widgets of its own. Right-click the desktop, choose **Add Widgets** and search for "Photon":

| Widget | Shows |
|---|---|
| Photon Clock | The time as figures or a dial, with an optional second time zone |
| Photon Telemetry | Processor, graphics card, memory, network and storage. The dedicated graphics card is picked by itself; choose another in its settings |
| Photon Now Playing | What any media player is playing, with its controls |
| Photon System Status | Updates, network, Tailscale, SSH and power. A click opens that page in Control Center |

Each has a **Plate** setting: lines only, veil or solid. They follow the Look as it changes.

## The boot menu

**Boot menu colours → Use this Look** gives the boot menu the same Look. The boot menu belongs to everyone on the computer, so this one asks for an administrator's password. It works with Secure Boot on: Photon re-signs the boot loader for you.

## From a terminal

```sh
photon-look list              # the installed Looks
photon-look set graphite
photon-look folders red-tab   # graphite | red-tab | outline | light
photon-look panel island      # top | rail | island | classic
photon-look motion reduced    # full | reduced | off
photon-look undo
```

A wallpaper you picked yourself is left alone; only Photon's own pictures follow the Look.
