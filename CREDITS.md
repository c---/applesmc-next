# Credits

applesmc-next builds on the work of the people below. Names are GitHub accounts
unless noted otherwise. Numbers are issues and pull requests of
[this repository](https://github.com/c---/applesmc-next).

If you are missing or something is wrong, please open an issue.

## Original driver

Nicolas Boichat and Henrik Rydberg wrote and rewrote `applesmc`, based on work by
Robert Love, Jesper Juhl and Hendrik Holtmann. Chris Osgood added the charge
thresholds.

## Code and ideas in version 0.2.0

- **MD82**: analysis of the crash on Linux 7.0 (#14); using the kernel's own `sbs`
  driver and finding the battery through the power supply class (#23); unavailable
  temperature sensors and optional fan keys (#24); finding that unlocked reads
  cause the errors in #18; support of TLP 1.10 and 1.11 in the plugin and the test
  with TLP's real functions.
- **jaredchu** (Jared Chu): the stop-only TLP plugin and its tests (#19), and long
  tests of charging, reboot and suspend.
- **michaelmoreira** (Michael Moreira Melo): locking and error handling of the
  thresholds (#12), and help for users in several issues.
- **zhea55** (Zhe Li): in a fork, finding and fixing the stale sensor index, the
  leaked workqueue, uninitialized calibration values, the light sensor race and the
  ignored probe failure.
- **yabo-boye**: showing that the battery may belong to another driver and may exist
  before this module is loaded (#16).
- **netlinux-ai** (Graham): the cause of the crash on Linux 7.0 and the first fix,
  which kept many Macs running (#15).
- **axet**: the fix for Linux 7.3 (#20) and testing.
- **jauling**: the report and logs of the read errors (#18), the placeholders in
  `dkms.conf`, and testing on Proxmox.
- **flo-at-work**: the report of the TLP 1.11 errors (#22).
- **slaughtering**, **Gigoo25** and **rand0mdud3**: ports to new kernels in their
  forks, and dropping the obsolete `CLEAN` from `dkms.conf`.
- **Lerm** (Alexey Makhmutov): the fix for Linux 6.15 (#10).
- **SirLouen**: finding that the LED threshold must be 2% below the limit (#3), and
  reports and tests for Linux 6.1 and 6.2 (#2).
- **maniacx**: questions that clarified the LED threshold (#5).

## Work outside of this repository

- **Jordan Brough**, on the Linux kernel mailing lists: charge thresholds for the
  mainline driver, and finding that the SMC silently ignores values it doesn't
  like, so that they must be read back.
- **Michal Szpakowski**, on the Linux kernel mailing lists: a similar patch, and
  the finding that some Macs lack the LED threshold.
- **Rafael J. Wysocki**, **Thomas Weißschuh** and **Lukas Wunner**: reviews of these
  patches that shaped this version, too.
- **edgar-granados-perez** and **siavasha**: charge limits for T2 Macs in
  [linux-t2-patches](https://github.com/t2linux/linux-t2-patches), and waiting for
  the battery with a notifier.
- **Thomas Koch**: TLP, and the plugins that `45-apple` is based on.

## Reports and tests

8ths, cokfenasikerim, Dualton, jfborges, Kandelai, Lechcher, lirenzhucn, MarRol777,
mattodinaturas, nonderbe, northcamel, OnFreund, rmmls, yyasynskyi and Zanop.
