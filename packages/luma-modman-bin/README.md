# luma-modman-bin

Repackages the upstream release artifact, pinned by version and checksum. Nothing is compiled here. Background, layout and open points: [docs/app-integration.md](../../docs/app-integration.md).

To update: change `pkgver` (and `_tag` where there is one) and the `sha256sums` in the `PKGBUILD`, then let CI build it. The app's own updater is switched off for packaged installs by the marker file `/usr/share/<app>/packaged`, where the app supports it.
