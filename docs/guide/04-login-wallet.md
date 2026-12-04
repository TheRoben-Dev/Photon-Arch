---
title: Login and the wallet
eyebrow: System
summary: The scenes at login, sleep, wake and power off, and a wallet that opens without asking.
page: kcm_photon_login
code: PG-04
---

# Login and the wallet

Both live on **Control Center → System → Login**. Neither needs an administrator's password.

## Power animations

Login, wake, sleep and power off each play a short scene on the beat of its own sound: two black shutters open from, or close to, a single white line, and the Photon name lights up on each knock. The **Preview** buttons play each one.

```sh
photon-curtain off           # pictures off (the sounds follow your sound settings)
photon-curtain on
photon-curtain wake          # play one now: login | wake | sleep | shutdown
```

Sleep waits for its scene before the computer goes down, and the wake scene opens over the lock screen.

## Open the wallet without asking

KDE's wallet keeps saved passwords (Wi-Fi, browsers, network shares). Normally it opens with the password you type at the login screen. With **automatic login**, or when you come back from Game Mode, nothing is typed, so the first app that needs a saved password makes the wallet ask.

Turn on **Open the wallet at login without asking** and type the wallet's password once. From then on it opens by itself.

```sh
photon-wallet status
photon-wallet remember       # asks for the wallet's password once
photon-wallet forget         # back to asking
```

> [!CAUTION]
> This is as safe as a wallet with an empty password. Photon keeps a key made from the password, never the password itself, in a file only you can read, but anyone who can use your account can read what the wallet holds. On a computer others can sit at, use a login password instead of automatic login.

A new user who logs in without a password and has no wallet yet gets one that never asks.
