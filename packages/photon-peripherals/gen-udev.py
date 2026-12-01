#!/usr/bin/python3
"""Write the udev rule that starts the offer when a recognised device is plugged in."""
import json, sys
entries = json.load(open(sys.argv[1]))["entries"]
vendors = sorted({m["vendor"] for e in entries for m in e["match"]})
usb = "|".join(vendors)
hid = "|".join(f"*:0000{v.upper()}:*" for v in vendors)
open(sys.argv[2], "w").write(f"""# Generated from peripherals.json by photon-peripherals' build.
# A device from a vendor in that list starts photon-peripherals.service in the
# session of each logged-in user, which offers the matching app once.
ACTION=="add", SUBSYSTEM=="usb", ENV{{DEVTYPE}}=="usb_device", ATTR{{idVendor}}=="{usb}", TAG+="systemd", ENV{{SYSTEMD_USER_WANTS}}+="photon-peripherals.service"
ACTION=="add", SUBSYSTEM=="hid", ENV{{HID_ID}}=="{hid}", TAG+="systemd", ENV{{SYSTEMD_USER_WANTS}}+="photon-peripherals.service"
""")
