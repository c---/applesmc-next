# applesmc-next

The Linux `applesmc` driver with battery charge thresholds for Intel MacBooks.

```
# echo 80 > /sys/class/power_supply/BAT0/charge_control_end_threshold
```

This stops charging at 80%. The Mac itself remembers the limit, so it stays
across reboots, power cycles and operating systems until you change it or reset
the SMC.

> **Version 0.2.0 needs testers.** It was tested on Linux 5.10 to 7.4 with a
> simulated SMC and battery, but not yet on a real Mac. See
> [Testing](#testing).

## Supported hardware

| Mac | Supported |
| --- | --- |
| Intel without T2 chip | Yes |
| Intel with T2 chip (most models from 2018 on) | No, use the kernel from [t2linux.org](https://t2linux.org) |
| Apple Silicon | No, use [Asahi Linux](https://asahilinux.org) |

## Install

Arch Linux: [applesmc-next-dkms](https://aur.archlinux.org/packages/applesmc-next-dkms)
in the AUR.

Other distributions: install `git`, `dkms` and the headers of your kernel, then
run this as root and reboot:

```
#!/bin/sh
set -e
REPO=https://github.com/c---/applesmc-next
TAG="$(git ls-remote --tags --refs "$REPO" | sed 's|.*/||' | grep -E '^[0-9.]+$' | sort -V | tail -n1)"
git clone --depth 1 --branch "$TAG" "$REPO" "/usr/src/applesmc-next-$TAG"
dkms install "applesmc-next/$TAG"
```

### Upgrading from 0.1.x

Remove the old version first. It replaced the kernel's `sbs` driver with its own
copy, which crashes on Linux 7.0 and doesn't build on 7.3. Version 0.2.0 works
with the kernel's own drivers.

```
# dkms remove applesmc-next/0.1.6 --all
# rm -r /usr/src/applesmc-next-0.1.6
```

After a reboot, `modinfo -F filename sbs` must not show a path with `updates`.

## Charge thresholds

The files are in `/sys/class/power_supply/BAT0/`:

| File | Values | Meaning |
| --- | --- | --- |
| `charge_control_end_threshold` | 10-100 | Charging stops at this percentage |
| `charge_control_full_threshold` | 10-100 | The MagSafe LED turns green at this percentage. Missing on Macs without that LED |
| `charge_control_start_threshold` | always 0 | Read-only. The hardware has no such setting, but some tools expect the file |

- If the battery is already above the limit, it isn't discharged. Run on battery
  power until it is below.
- Some Macs refuse low limits. Writing one fails with "Invalid argument" and the
  old limit stays.
- The LED threshold is cosmetic. Set it at least 2% below the end threshold,
  because the battery tends to stay slightly under its limit. For example, use 78
  with a limit of 80.
- With `sudo`, use `echo 80 | sudo tee /sys/class/power_supply/BAT0/charge_control_end_threshold`.
  In `sudo echo 80 > file`, the file is opened without root permissions.

## TLP

[TLP](https://linrunner.de/en/tlp/tlp.html) 1.5 or later can set the limit with
the plugin in this repository. The AUR package installs it. Otherwise:

```
# cp /usr/src/applesmc-next-*/45-apple /usr/share/tlp/bat.d/
```

Then set `STOP_CHARGE_THRESH_BAT0=80` in `/etc/tlp.conf`.
`START_CHARGE_THRESH_BAT0` is ignored. Replace the plugin of version 0.1.x, as it
doesn't work with TLP 1.10 and later.

## Fans and temperatures

They work like in the kernel's own driver. The files are available both in the
old place, `/sys/devices/platform/applesmc.768/`, and on the hwmon device with the
names Linux uses since 7.3 (`fan1_target` and `pwm1_enable` for `fan1_output` and
`fan1_manual`).

Sensors that the SMC reports as unavailable give an error instead of a bogus
temperature such as -127 °C.

## Troubleshooting

- **The threshold files are missing.** Check that this driver is in use:
  `cat /sys/module/applesmc/version` must show 0.2.0. If it doesn't, reboot. If
  that doesn't help, `dkms status` shows whether the module was built. With Secure
  Boot, the module must be signed with an enrolled key.
- **`no usable SMC at port 0x300`.** The Mac has a T2 chip, see above.

## Testing

Reports are welcome, including those that everything works. Please
[open an issue](https://github.com/c---/applesmc-next/issues) with the output of:

```
cat /sys/class/dmi/id/product_name; uname -r
cat /sys/module/applesmc/version; modinfo -F filename applesmc sbs
sudo dmesg | grep -iE 'applesmc|sbs|BAT0'
grep . /sys/class/power_supply/BAT0/charge_control_*
sensors
```

And tell us if

- charging stops at the limit, and which limits are refused
- the limit is still set after a reboot and after suspend
- the LED, the fans and the keyboard backlight work
- the log has new messages from `applesmc` after a few hours of use

`tests/tlp-plugin.sh` tests the TLP plugin. It works on any computer that has TLP.

## Future

There are [patches](https://lore.kernel.org/all/20260930222650.1883805-1-jordan@brough.org/)
that add `charge_control_end_threshold` to the kernel's own driver. Once your
kernel has them, you no longer need this one, unless you want to set the LED
threshold.

## Credits

See [CREDITS.md](CREDITS.md).
