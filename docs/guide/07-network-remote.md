---
title: Network and remote access
eyebrow: Connect
summary: Open at home, closed everywhere else, and reachable from anywhere through your own tailnet.
page: kcm_photon_tailscale
code: PG-07
---

# Network and remote access

## Home network

Photon's firewall knows two kinds of network: **home** and everything else. On your home network your phone and other computers can reach this one: AirPlay, and remote login when it is on. In a café or a hotel both stay closed.

Open **Control Center → Network → Home network** and turn on **This is my home network** while connected at home. It is remembered for each network.

```sh
photon-airplay home status
sudo photon-airplay home on      # the networks connected now are home
```

## Remote login (SSH)

SSH is installed but off until you turn it on, in Welcome or at **Control Center → Remote access**. Only devices on the home network can reach it, and nobody can log in as root.

1. Turn on **Allow remote login**.
2. Under **Keys**, paste a public key (it starts with `ssh-ed25519` or `ssh-rsa`), or type `github:NAME` to add the keys of a GitHub account.
3. Turn off **Allow passwords** once a key works. Keys are safer.

The page shows the exact `ssh you@address` line to use, with a Copy button.

```sh
photon-ssh status
sudo photon-ssh on
photon-ssh add-key github:TheRoben-Dev
sudo photon-ssh passwords off
```

## Tailscale

Tailscale is your own private network: reach this computer from your phone or laptop wherever you are, and your other devices from here, without opening anything to the internet. It is Arch's own package and updates with the system.

Open **Control Center → Network → Tailscale**.

1. **Turn on.** Asks for your password once, then opens Tailscale's sign-in page in the browser. Sign in with Google, Microsoft, GitHub, Apple or your own provider; a new account creates your tailnet.
2. The page moves to **Connected** by itself and lists your devices with when each was last seen.

After that, every switch on the page works without a password:

| Switch | What it does |
|---|---|
| Connected | Join or leave the tailnet; you stay signed in |
| Exit node | Send this computer's internet traffic through another device |
| Use networks your devices share | Reach whole networks a device shares (subnet routes) |
| Tailscale DNS | Reach devices by name (MagicDNS) |
| Tailscale SSH | Let Tailscale handle SSH logins to this computer |

**Offer this computer as an exit node** asks for a password, and has to be approved in Tailscale's admin console. **Turn off** (password) stops Tailscale; it stays off after a restart.

> [!NOTE]
> Over Tailscale, SSH works from anywhere once Remote access is on. AirPlay does not: it needs the local network.

```sh
photon-tailscale status
photon-tailscale set exit-node none
photon-tailscale set routes on       # dns | routes | lan | ssh  on|off
```
