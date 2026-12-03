# Screening: requests from Photon

Status: request 1 fixed upstream (Screening PR 3, 2026-11-30); Photon now uses the PKGBUILD unmodified. Screening 1.1.2 ships as Photon's screenshot app (2026-11-30), built
from `linux/packaging/arch/PKGBUILD`. Photon follows `docs/INTEGRATION.md` as is.

## 1. PKGBUILD: the LICENSE path for 1.1.2 (small fix)

`package()` installs `Screening-$pkgver/LICENSE`, but the `linux-v1.1.2`
archive unpacks to `Screening-linux-v1.1.2/` (`$_dir`), so `makepkg` stops in
`package()` with "cannot stat". Photon's copy uses `"$_dir/LICENSE"`. The same
line is right again from 1.1.3 on, once `_dir="Screening-$pkgver"`, so using
`$_dir` there covers both.

Checked: GitHub's archive of `linux-v1.1.2` has the PKGBUILD's sha256
(`1bb895a4…387d1`, reproduced with `git archive --prefix=Screening-linux-v1.1.2/`).
