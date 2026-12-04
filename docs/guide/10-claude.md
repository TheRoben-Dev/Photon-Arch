---
title: Claude on Photon
eyebrow: Apps and play
summary: Claude Code in the terminal and the Claude desktop app, installed straight from Anthropic and always current.
code: PG-10
---

# Claude on Photon

Both are optional packages. Anthropic's licence does not allow anyone else to redistribute their software, so Photon ships a small installer that fetches it from Anthropic on your computer. pacman never talks to Anthropic, so an outage there can never hold up an OS update.

## Claude Code (terminal)

```sh
sudo pacman -S photon-claude-code
claude
```

The first `claude` installs Claude Code with Anthropic's own installer into your `~/.local`. From then on it updates itself in the background.

```sh
claude --photon-reinstall                 # run Anthropic's installer again
PHOTON_CLAUDE_CHANNEL=stable claude       # at install: Anthropic's week-old channel
```

## Claude desktop app

The desktop app has Chat, Cowork and Claude Code in one window.

```sh
sudo pacman -S photon-claude-desktop
```

**Claude** appears in the launcher. The first start downloads the app from Anthropic's signed repository, checks it against Anthropic's pinned signing key and installs it into `/opt/claude-desktop`. A daily timer keeps it current.

```sh
photon-claude-desktop status          # what is installed
photon-claude-desktop check           # is a newer version out?
sudo photon-claude-desktop update     # install it now
```

> [!NOTE]
> Anthropic's Linux desktop app is a beta, and Arch is not a distribution Anthropic supports. Cowork runs its tasks in a small virtual machine; the parts it needs (QEMU, OVMF, virtiofsd) come from Arch and are installed with the package.
