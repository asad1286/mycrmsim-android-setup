#!/usr/bin/env bash
# Read-only health check for an Android phone running the myCRMSIM SMS Gateway app.
# Changes nothing on the phone. Never prints the device serial.
# Usage: scripts/health_check.sh            (package defaults to com.mysmsgateway.v2)
#        GATEWAY_PKG=other.package scripts/health_check.sh
set -u
PKG="${GATEWAY_PKG:-com.mysmsgateway.v2}"
fail=0
ok()   { echo "PASS  $*"; }
warn() { echo "WARN  $*"; }
bad()  { echo "FAIL  $*"; fail=1; }

command -v adb >/dev/null || { echo "FAIL  adb is not installed on this computer"; exit 2; }

state="$(adb get-state 2>&1 | tr -d '\r')"
case "$state" in
  device) ok "phone connected and authorized" ;;
  *unauthorized*) bad "phone is 'unauthorized': unlock it and tap Allow. No popup? Turn USB debugging off and back on with the phone unlocked."; exit 1 ;;
  *) bad "no phone found over adb ($state)"; exit 1 ;;
esac

sh() { adb shell "$@" 2>/dev/null | tr -d '\r'; }

maker="$(sh getprop ro.product.manufacturer)"
echo "INFO  Android $(sh getprop ro.build.version.release), $maker $(sh getprop ro.product.model)"

# Makers whose own battery managers stop background apps. Their switches are not
# readable over adb, so only remind the owner to check them by hand.
case "$(echo "$maker" | tr '[:upper:]' '[:lower:]')" in
  samsung) echo "NOTE  Samsung: confirm the gateway is in Never sleeping apps and its battery is Unrestricted (gateway-setup Step 16b)" ;;
  xiaomi|redmi|poco) echo "NOTE  Xiaomi: confirm Autostart on, battery No restrictions, and the app locked in Recents (gateway-setup Phase 1b)" ;;
  oppo|realme|oneplus) echo "NOTE  $maker: confirm Auto launch on, background activity allowed, and the app locked in Recents (gateway-setup Phase 1b)" ;;
  vivo|iqoo) echo "NOTE  vivo: confirm background power is Allow and Autostart is on (gateway-setup Phase 1b)" ;;
  huawei|honor) echo "NOTE  $maker: confirm App launch is Manage manually with all switches on (gateway-setup Phase 1b)" ;;
esac

installed=0
if sh pm list packages | grep -qx "package:$PKG"; then
  installed=1
  ok "gateway app installed ($(sh dumpsys package "$PKG" | grep -m1 versionName | xargs))"
  [ -n "${GATEWAY_LATEST:-}" ] && ! sh dumpsys package "$PKG" | grep -m1 versionName | grep -q "=$GATEWAY_LATEST" \
    && warn "gateway app is not version $GATEWAY_LATEST (the latest you set in GATEWAY_LATEST)"
else
  bad "gateway app $PKG is not installed: the app checks below are skipped, the phone checks still run"
fi

app_checks() {
[ -n "$(sh pidof "$PKG")" ] && ok "gateway app is running" || bad "gateway app is not running"

role="$(sh cmd role get-role-holders android.app.role.SMS)"
if [ "$role" = "$PKG" ]; then
  ok "gateway is the default SMS app, so RCS in Google or Samsung Messages cannot take replies"
else
  bad "default SMS app is '$role', not the gateway. Replies can be lost to RCS."
fi

bucket="$(sh am get-standby-bucket "$PKG")"
[ "$bucket" = "5" ] && ok "standby bucket 5 (exempt from battery limits)" || warn "standby bucket is $bucket (5 means exempt)"

sh dumpsys deviceidle whitelist | grep -q "$PKG" && ok "on the battery optimisation whitelist" || bad "not on the battery optimisation whitelist"

for p in SEND_SMS RECEIVE_SMS READ_SMS READ_PHONE_STATE READ_CALL_LOG READ_CONTACTS POST_NOTIFICATIONS; do
  if sh dumpsys package "$PKG" | grep -q "android.permission.$p: granted=true"; then ok "permission $p granted"
  else warn "permission $p not granted"; fi
done

ops="$(sh appops get "$PKG")"
echo "$ops" | grep -q "ACCESS_RESTRICTED_SETTINGS: allow" && ok "restricted settings allowed" || warn "restricted settings not shown as allowed"
}
[ "$installed" = 1 ] && app_checks

[ "$(sh settings get global airplane_mode_on)" = "1" ] && bad "airplane mode is ON: the phone cannot send" || ok "airplane mode is off"

batt="$(sh dumpsys battery)"
level="$(echo "$batt" | awk -F': ' '/^ *level/{print $2}')"
if echo "$batt" | grep -qE "(AC|USB|Wireless) powered: true"; then ok "battery ${level}% and charging"
else warn "battery ${level}% and NOT charging"; fi

[ "$(sh settings get global low_power)" = "1" ] && warn "power saving mode is ON" || ok "power saving mode is off"

exit $fail
