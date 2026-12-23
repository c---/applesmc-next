#!/bin/sh
# Test the 45-apple plugin with the real helper functions of a TLP release and
# a fake battery. Needs no Apple hardware and no root, and changes nothing
# outside a temporary directory.
#
# Usage: tests/tlp-plugin.sh [TLP directory]
#
# The directory is either an installed TLP (default: /usr/share/tlp) or a
# checkout of its source code.
#
# Copyright (c) 2026 Jared Chu (test cases), MD82 (use of the real helpers)
# SPDX-License-Identifier: GPL-2.0-or-later

# No "set -eu": TLP relies on unset variables and non-zero return codes.
# shellcheck disable=SC1090,SC1091,SC2034,SC2154,SC2317

tlp=${1:-/usr/share/tlp}
base=$tlp/tlp-func-base
[ -f "$base" ] || base=$base.in
if [ ! -f "$base" ]; then
    echo "No TLP found in $tlp" >&2
    exit 1
fi

T=$(mktemp -d) || exit 1
trap 'rm -rf "$T"' EXIT
mkdir -p "$T/ps/BAT0" "$T/bat.d" "$T/mod" "$T/nomod"
fail=0

check () { # $1: description, $2: expected, $3: actual
    if [ "$2" = "$3" ]; then
        echo "ok   $1"
    else
        echo "FAIL $1: expected '$2', got '$3'"
        fail=1
    fi
}

# Load the plugin through TLP's own functions, with redirected paths
sed "s|^readonly BATDRV_APPLESMC_NEXT_MD=.*|BATDRV_APPLESMC_NEXT_MD=$T/mod|" \
    "$(dirname "$0")/../45-apple" > "$T/bat.d/45-apple"
sed "s|^readonly ACPIBATDIR=.*|ACPIBATDIR=$T/ps|" \
    "$tlp/func.d/35-tlp-func-batt" > "$T/batt"
. "$base"
. "$T/batt"
. "$tlp/func.d/tlp-func-stat"
echo_debug () { :; }
echo_message () { printf '%s\n' "$*" >&2; }
unlock_tlp () { :; }
ACPIBATDIR=$T/ps
X_SOC_CHECK=1
NATACPI_ENABLE=1
. "$T/bat.d/45-apple"
select_batdrv () { batdrv_init; }

# Log all attempts to write. Real files would hide a forbidden write to the
# start threshold if the test runs as root.
: > "$T/writes"
WRITE_FAIL=0
write_sysf () {
    printf '%s\n' "$2" >> "$T/writes"
    [ "$WRITE_FAIL" = 0 ] || return 1
    printf '%s\n' "$1" > "$2"
}
writes () { grep -c . "$T/writes"; }

B=$T/ps/BAT0
STOP=$B/charge_control_end_threshold
START=$B/charge_control_start_threshold
LED=$B/charge_control_full_threshold
echo 1 > "$B/present"
echo 100 > "$STOP"
echo 0 > "$START"
echo 42 > "$B/cycle_count"
echo Discharging > "$B/status"
echo ACME > "$B/manufacturer"
echo 5000000 > "$B/charge_full_design"
echo 4000000 > "$B/charge_full"
echo 3000000 > "$B/charge_now"
echo 1000000 > "$B/current_now"
echo 11100000 > "$B/voltage_min_design"
echo 12000000 > "$B/voltage_now"

# --- detection
BATDRV_APPLESMC_NEXT_MD=$T/none
batdrv_init; check "other hardware is declined" 1 $?
BATDRV_APPLESMC_NEXT_MD=$T/mod
mv "$STOP" "$T/stop"
batdrv_init; check "applesmc without a stop threshold is declined" 1 $?
mv "$T/stop" "$STOP"
for v in X_BAT_PLUGIN_DENYLIST X_BC_PLUGIN_DENYLIST; do
    eval "$v=applesmc"
    batdrv_init; check "$v" 1 $?
    eval "$v="
done
for v in X_BAT_PLUGIN_SIMULATE X_SIMULATE_BC_PLUGIN; do
    eval "$v=other"
    batdrv_init; check "$v=other" 1 $?
    eval "$v=applesmc"; BATDRV_APPLESMC_NEXT_MD=$T/none
    batdrv_init; check "$v=applesmc" 0 $?
    eval "$v="; BATDRV_APPLESMC_NEXT_MD=$T/mod
done
batdrv_init; check "hardware is detected" 0 $?
check "plugin name" applesmc "$_batdrv_selected"
check "threshold method" natacpi "$_bm_thresh"
batdrv_select_battery BAT1; check "missing BAT1" 1 $?
batdrv_select_battery DEF; check "default battery" BAT0 "$_bat_str"
check "start threshold in tlp-stat" "(not supported)" "$(batdrv_read_threshold start 1)"

# --- tlp setcharge, fullcharge
setcharge_battery 75 80 > "$T/out" 2>&1; check "setcharge 75 80" 0 $?
check "stop threshold is 80" 80 "$(cat "$STOP")"
check "user is told about start" 1 "$(grep -c '75 (ignored' "$T/out")"
setcharge_battery 0 70 BAT0 2> /dev/null; check "setcharge 0 70 BAT0" 0 $?
check "stop threshold is 70" 70 "$(cat "$STOP")"
n=$(writes)
setcharge_battery 0 70 BAT0 2> /dev/null; check "same value again" 0 $?
for v in 0 9 101 1000 -5 80.5 abc "8 0" ""; do
    batdrv_write_thresholds "" "$v" 0; check "stop threshold '$v' is rejected" 2 $?
done
check "no writes for unchanged and invalid values" "$n" "$(writes)"
batdrv_write_thresholds "" 10 0; check "minimum" "0 10" "$? $(cat "$STOP")"
setcharge_battery DEF DEF BAT0 2> /dev/null; check "fullcharge" "0 100" "$? $(cat "$STOP")"

# --- configuration
START_CHARGE_THRESH_BAT0=35
STOP_CHARGE_THRESH_BAT0=80
batdrv_apply_configured_thresholds; check "apply configuration" "0 80" "$? $(cat "$STOP")"
setcharge_battery 0 90 2> /dev/null
setcharge_battery BAT0 2> /dev/null; check "setcharge BAT0" "0 80" "$? $(cat "$STOP")"
STOP_CHARGE_THRESH_BAT0=
batdrv_apply_configured_thresholds 2> "$T/out"; check "not configured" "0 80" "$? $(cat "$STOP")"
check "not configured is silent" 0 "$(grep -c . "$T/out")"
STOP_CHARGE_THRESH_BAT0=5
batdrv_apply_configured_thresholds 2> "$T/out"; check "invalid configuration" "0 80" "$? $(cat "$STOP")"
check "invalid configuration is reported" 1 "$(grep -c 'STOP_CHARGE_THRESH_BAT0="5"' "$T/out")"

# --- charge level above the stop threshold (75% now)
batdrv_select_battery BAT0
check "charge level" 75 "$(batdrv_calc_soc)"
batdrv_check_soc_gt_stop; check "75 is not above 80" 1 $?
echo 60 > "$STOP"; batdrv_check_soc_gt_stop; check "75 is above 60" 0 $?
echo 0 > "$B/charge_full"; batdrv_check_soc_gt_stop; check "bogus battery data" 1 $?
echo 4000000 > "$B/charge_full"

# --- tlp-stat -b
for verbose in 0 1; do for led in 0 1; do
    if [ $led = 1 ]; then echo 58 > "$LED"; else rm -f "$LED"; fi
    batdrv_init
    batdrv_show_battery_data $verbose > "$T/out" 2> "$T/err"
    d="tlp-stat verbose=$verbose led=$led"
    check "$d: errors" "" "$(cat "$T/err")"
    check "$d: cycle count" 1 "$(grep -c 'cycle_count .* 42' "$T/out")"
    check "$d: status" 1 "$(grep -c 'status .* Discharging' "$T/out")"
    check "$d: charge" 1 "$(grep -cE 'charge_now .* 3000 \[mAh\]' "$T/out")"
    check "$d: level" 1 "$(grep -cE '^Charge .* 75(\.0)? \[%\]' "$T/out")"
    check "$d: capacity" 1 "$(grep -cE '^Capacity .* 80(\.0)? \[%\]' "$T/out")"
    check "$d: stop" 1 "$(grep -c 'end_threshold .* 60 \[%\]' "$T/out")"
    check "$d: led" $led "$(grep -c 'full_threshold .* 58 \[%\]' "$T/out")"
    check "$d: voltage" $verbose "$(grep -c 'voltage_now .* 12000 \[mV\]' "$T/out")"
done; done
batdrv_recommendations > "$T/out" 2>&1; check "recommendations" 0 $?

# --- errors
WRITE_FAIL=1
batdrv_write_thresholds "" 80 0; check "write error" "5 60" "$? $(cat "$STOP")"
WRITE_FAIL=0
n=$(writes)
X_THRESH_SIMULATE_READERR=1
batdrv_write_thresholds "" 80 0; check "read error" 4 $?
check "read error in tlp-stat" "(read error)" "$(batdrv_read_threshold stop 1)"
check "no write after a read error" "$n" "$(writes)"
X_THRESH_SIMULATE_READERR=
NATACPI_ENABLE=0
batdrv_init; check "disabled by configuration" "0 32 none" "$? $_natacpi $_bm_thresh"
setcharge_battery 0 80 2> /dev/null; check "setcharge while disabled" 255 $?
NATACPI_ENABLE=1

# --- battery is called BAT1
mv "$B" "$T/ps/BAT1"
batdrv_init; check "BAT1 only" 0 $?
STOP_CHARGE_THRESH_BAT0=50
STOP_CHARGE_THRESH_BAT1=65
batdrv_apply_configured_thresholds
check "BAT1 configuration" 65 "$(cat "$T/ps/BAT1/charge_control_end_threshold")"
echo 0 > "$T/ps/BAT1/present"
batdrv_init; check "no battery" 2 $?

check "start and LED thresholds were never written" 0 "$(grep -vc '/charge_control_end_threshold$' "$T/writes")"

[ $fail = 0 ] && echo "PASS" || echo "FAILED"
exit $fail
