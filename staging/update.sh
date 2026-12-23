#!/bin/sh
# Fetch the current mainline driver to compare it with ../applesmc/applesmc.c
# NOTE: the "newer" check doesn't work on the kernel.org web server
cd "$(dirname "$0")" || exit 1
wget --no-if-modified-since -N -O applesmc.c "https://git.kernel.org/pub/scm/linux/kernel/git/stable/linux.git/plain/drivers/hwmon/applesmc.c?h=linux-rolling-stable"
