# Photon's overrides first in XDG_DATA_DIRS (photon-control-center, D-24).
# Same as /usr/lib/environment.d/60-photon-xdg.conf, for login shells and
# display managers that do not read environment.d.
case ":${XDG_DATA_DIRS:-}:" in
  *:/usr/share/photon/xdg:*) ;;
  *) export XDG_DATA_DIRS="/usr/share/photon/xdg:${XDG_DATA_DIRS:-/usr/local/share:/usr/share}" ;;
esac
