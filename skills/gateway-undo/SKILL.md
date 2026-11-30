---
name: gateway-undo
description: Put an Android phone back to normal after it was set up as a myCRMSIM SMS Gateway device, for example a personal phone used for a test. Restores the default SMS app, removes the gateway app, and reminds the owner to turn Play Protect, RCS and USB debugging back on. Use when asked to "undo the gateway setup", "put my phone back to normal", "remove the gateway from this phone".
---

# Undo the gateway setup

Package name: `com.mysmsgateway.v2` (or `GATEWAY_PKG`). Call it `$PKG`.

## Rules

1. Ask before every change, as in the `gateway-setup` skill. The owner can give one yes for the whole list.
2. Never print the device serial, phone numbers or contact names.
3. Do the dashboard step first. A phone removed from the phone side but still assigned in the dashboard keeps getting messages queued for it, which never send.

## Steps

| Step | Who | How | Verify |
|---|---|---|---|
| 1. Free the SIM in the dashboard | Owner, or Claude in Chrome with a yes | Subaccount SIM: for each sub-account using this phone, set Workspace SIM to another SIM or No SIM, and remove it from any user under Assign SIMs. Then Devices, Android Devices: delete this device only if the owner says so. Never touch other devices. | no sub-account lists this phone's SIM |
| 2. Default SMS app back | Claude | `adb shell cmd role add-role-holder android.app.role.SMS com.google.android.apps.messaging` (or `com.samsung.android.messaging` if the owner used Samsung Messages). If it does nothing, the owner sets it in Settings, Apps, Default apps, SMS app. | `adb shell cmd role get-role-holders android.app.role.SMS` shows the messaging app, not `$PKG` |
| 3. Remove the app | Claude | `adb uninstall $PKG` | `adb shell pm list packages \| grep mysmsgateway` prints nothing |
| 4. RCS back on | Owner, by hand | Google Messages, profile picture, Messages settings, RCS chats (or Chat features), On. | owner confirms |
| 5. Play Protect back on | Owner, by hand | Play Store, profile icon, Play Protect, settings gear, turn scanning on. | `adb shell settings get global package_verifier_user_consent` |
| 6. USB debugging off | Owner, by hand | Settings, Developer options, USB debugging off. Do this last: adb stops working after it. | `adb devices` no longer lists the phone |

Texts the phone received while it was the gateway stay in the CRM. Removing the app does not delete them there.
