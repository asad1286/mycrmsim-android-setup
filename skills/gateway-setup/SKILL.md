---
name: gateway-setup
description: Set up an Android phone as a myCRMSIM SMS Gateway device from start to finish. Claude drives the phone over USB with adb and drives the myCRMSIM and HighLevel dashboards with Claude in Chrome, following myCRMSIM's own 17-step setup guide. Use when asked to "set up the gateway phone", "connect a new Android to myCRMSIM", "add a SIM device", or "do the myCRMSIM setup for me".
---

# myCRMSIM Android gateway setup

Source guide: https://support.mycrmsim.com/article/setting-up-your-android-device-with-mycrmsim-sms-gateway
Read it first. If the guide and this file disagree, the guide wins, and tell the owner what changed.

## What is proven and what is not

- **Proven on a real phone** (Galaxy A14, Android 15, gateway app 10.9.19): connecting over adb and every read-only check in the `gateway-health` skill.
- **Proven on a second phone** (Galaxy A06, SM-A065F, Android 16, gateway app 10.9.29, 1 Dec 2026): installing the APK, granting the permissions, the battery whitelist, allowing restricted settings, making the gateway the default SMS app, and a test text out and a reply back through HighLevel. Marked PROVEN below.
- **Only Samsung phones have been tried.** Other makers (Xiaomi, Oppo, Vivo and others) add their own install and battery switches: see Phase 1b. Those rows are UNTESTED.
- **Not yet run end to end:** every command below marked UNTESTED, and every dashboard step. Treat each as a first attempt. Run it, verify with the read-only check next to it, and fall back to asking the owner to tap it by hand if the check does not pass.

Say this to the owner before starting. Do not present an untested step as certain.

## Rules

1. **Ask before every write.** Each step that changes the phone or a dashboard gets a one-line "about to do X, ok?" and waits for a yes. The owner can grant a blanket yes for the whole run.
2. **The owner logs in.** Never type, read aloud, store or log a password, a login token, an API key or a QR code's contents. The owner signs in to the dashboards and approves any HighLevel permission screen.
3. **Never send a text without the owner approving the exact words and the recipient.** The Step 17 test goes to the owner's own number only.
4. **Never print the device serial, phone numbers or contact names.** Nothing from this run gets committed anywhere.
5. **Verify after each step** with the read-only check listed. A command returning no error is not proof.
6. **A setup phone, not a personal phone, when there is a choice.** myCRMSIM advises a dedicated SIM for bulk sending.
7. When done, run the `gateway-health` skill, then tell the owner to turn USB debugging off. To undo the setup later, use the `gateway-undo` skill.

## Tools needed

- `adb` on the computer Claude Code runs on, and a USB cable that carries data.
- Claude in Chrome, with the owner already signed in to the myCRMSIM dashboard and HighLevel.

Package name used below: `com.mysmsgateway.v2`. Call it `$PKG`.

## Phase 0: before the phone

Guide prerequisites: HighLevel is connected to the myCRMSIM dashboard, and the sub-account is added.

With Claude in Chrome, open the myCRMSIM dashboard and confirm the sub-account is listed. If HighLevel is not connected yet, open the connect screen and stop. The owner clicks through the HighLevel sign-in and approval. Then confirm the sub-account shows.

## Phase 1: connect the phone

Follow "Connect" in the `gateway-health` skill. The owner turns on USB debugging and taps Allow. That part cannot be automated.

## Phase 1b: phone maker and Android version

Read both before Phase 2 and tell the owner which extra steps their phone needs:

```
adb shell getprop ro.product.manufacturer
adb shell getprop ro.build.version.release
```

**Android version**

| Android | What changes |
|---|---|
| 13 and up | All steps apply. |
| 10 to 12 | `POST_NOTIFICATIONS` and Step 7a (restricted settings) do not exist there. A grant error for them is expected: skip them. |
| 9 or lower | `cmd role` does not exist, so Step 15 is by hand: Settings, Apps, Default apps, SMS app. Whether the gateway app runs this old is unknown: ask myCRMSIM support first. |

**Phone maker.** Only Samsung is PROVEN. Every other row is UNTESTED and comes from how these makers' Android skins are known to behave. Menu names move between versions: if a menu is missing, ask the owner to search for it in Settings.

| `manufacturer` | Extra steps | When |
|---|---|---|
| `samsung` | Step 16b. PROVEN. | Step 16 |
| `Google`, `motorola`, `HMD Global` / `Nokia` | None known. Stock Android. | |
| `Xiaomi`, `Redmi`, `POCO` | 1. Developer options: turn on **Install via USB** and **USB debugging (Security settings)**. Both need a Mi account signed in and often a SIM. Without them `adb install` fails with `INSTALL_FAILED_USER_RESTRICTED` and `pm grant` fails with a security error. 2. Settings, Apps, the gateway app: **Autostart** on, Battery saver **No restrictions**, Other permissions: allow **Send SMS / Service SMS** and **Display pop-up windows while running in the background**. 3. Lock the app in Recents (long-press its card, padlock). | 1 before Step 4. 2 and 3 at Step 16 |
| `OPPO`, `realme`, `OnePlus` | 1. Developer options: turn on **Disable permission monitoring** (newer versions) before Step 6, or `pm grant` fails. 2. Settings, Apps, the gateway app: **Auto launch** / **Allow auto launch** on, Battery **Allow background activity** on and **Don't optimise**. 3. Lock the app in Recents. | 1 before Step 6. 2 and 3 at Step 16 |
| `vivo`, `iQOO` | Settings, Battery, **Background power consumption management**: the gateway app on **Allow**. Settings, Apps, the gateway app: **Autostart** on. Lock the app in Recents. | Step 16 |
| `HUAWEI`, `HONOR` | Settings, Battery, App launch: the gateway app **Manage manually** with all three switches on. Newer Huawei phones have no Google Play services: tell the owner the gateway may not get push messages and to check with myCRMSIM support before going further. | Step 16 |
| anything else | No known extra steps. Watch for an extra "autostart" or "background" switch in the app's settings page and turn it on. | Step 16 |

If a command in Phase 2 fails with a security or permission error on a non-Samsung phone, check this table first, have the owner flip the switch, then run the command again. Report every row you used in Phase 3 so the next run knows which ones worked.

## Phase 2: the guide's steps, one by one

| Guide step | Who does it | How | Verify |
|---|---|---|---|
| 1. Play Protect off | Owner, by hand | Play Store, profile icon, Play Protect, turn scanning off. UNTESTED adb route: `adb shell settings put global package_verifier_user_consent -1` | `adb shell settings get global package_verifier_user_consent` |
| 2. RCS off | Owner, by hand | Google Messages or Samsung Messages settings, as in the guide. No dependable adb switch is known. Step 15 covers the same risk. | after Step 15, the SMS role check |
| 3. Download the app | Claude | Download the APK from https://get.mysmsgateway.app on the computer, into a new empty folder. Do not commit it. | file exists, is an APK |
| 4. Install | Claude | PROVEN: `adb install -r <file>.apk` | `adb shell pm list packages \| grep mysmsgateway` |
| 5. Shortcut | Skip | Optional in the guide. | |
| 6. Allow all permissions | Claude | PROVEN: `adb shell pm grant $PKG android.permission.X` for each of SEND_SMS, RECEIVE_SMS, READ_SMS, RECEIVE_MMS, READ_PHONE_STATE, READ_PHONE_NUMBERS, CALL_PHONE, ANSWER_PHONE_CALLS, READ_CALL_LOG, READ_CONTACTS, POST_NOTIFICATIONS, CAMERA. Battery: `adb shell dumpsys deviceidle whitelist +$PKG` | `adb shell dumpsys package $PKG \| grep granted=true` and `adb shell dumpsys deviceidle whitelist \| grep mysmsgateway` |
| 7a. Allow restricted settings | Claude | PROVEN: `adb shell appops set $PKG ACCESS_RESTRICTED_SETTINGS allow` | `adb shell appops get $PKG \| grep RESTRICTED` shows `allow` |
| 7b. Stop "pause app if unused" | Claude | UNTESTED: `adb shell appops set $PKG AUTO_REVOKE_PERMISSIONS_IF_UNUSED ignore` | `adb shell appops get $PKG \| grep AUTO_REVOKE` |
| 8. Log in on the phone | Owner + Claude | Claude opens the app: `adb shell monkey -p $PKG 1`. The owner scans the QR from Step 9 with the phone. | app shows logged in |
| 9. Add the device | Claude in Chrome | Dashboard: Devices, Android Devices, Add New Device. Leave the QR on screen for the owner to scan. Never read out or copy the token. Once connected, name the device and Save. | device row shows Active |
| 10. Open SIM assignment | Claude in Chrome | Dashboard: Subaccount SIM, find the sub-account, click the orange plus in the SIM Card column. | Assign SIMs modal is open |
| 11. Default SIM | Claude in Chrome | Workspace SIM dropdown, pick the SIM the owner names. Ask which SIM. Do not guess. On a dual SIM phone, ask the owner which number is the gateway line. | Close and reopen the Assign SIMs modal: Workspace SIM shows a SIM of **this** phone (its device name and number), not another device. Write down the sub-account name: Step 17 must use it. |
| 12 to 13. Per-user SIMs | Claude in Chrome | Only if the owner wants different SIMs per user: Assign new SIM, user, SIM, Assign. | rows listed |
| 14. Message routing | Claude in Chrome | Message Routing for the sub-account. Make sure SMS is in the order the owner wants. Read the order back to the owner, then Save. | saved order matches |
| 15. Default SMS app | Claude | PROVEN: `adb shell cmd role add-role-holder android.app.role.SMS $PKG`. If it does nothing, the owner sets it in Settings, Default apps. | `adb shell cmd role get-role-holders android.app.role.SMS` returns `$PKG` |
| 16. In-app settings | Owner, by hand | In the app: Keep Alive in Background on, **Sync Received on** (without it the phone takes replies but never sends them to the CRM), pick the SIM on a dual SIM phone. | owner confirms. Then `adb shell pidof $PKG` |
| 16b. Samsung battery (Samsung phones only) | Owner, by hand | Settings, Battery, Background usage limits: add the gateway app to **Never sleeping apps**, and turn **Put unused apps to sleep** off. Settings, Apps, the gateway app, Battery: **Unrestricted**. Settings, Battery, More battery settings: **Adaptive battery** off. Samsung puts apps to sleep on its own, outside Android's battery whitelist, and a sleeping gateway stops sending. | owner confirms. Then `adb shell am get-standby-bucket $PKG` returns `5` or `10` |
| 17. Test | Owner + Claude | First run the **HighLevel connector check** and the sub-account check below. Then the owner approves one test text to their own number, sent from **that** sub-account in the CRM. Wait two minutes and re-read its status. The owner replies from another phone and Claude confirms the reply shows in the CRM. | status is not "failed", the text arrived from this phone's number, reply is visible |

### ⚠️ HighLevel connector check — do this before Step 17

> **IMPORTANT.** Once the app is installed and the device's SIM is assigned (Steps 9 to 11), the HighLevel (LeadConnector) connector Claude uses must be connected to **the same sub-account the device's SIM is assigned to**. Claude sends the test text through that connector, and a text always leaves from the SIM of the sub-account it is sent from. If the connector is on another sub-account, the test goes out from another phone, and it proves nothing about this one.
>
> 1. List the sub-accounts the connector reaches (`list_locations`). Say them to the owner.
> 2. If the Step 11 sub-account is in the list, use its location id for every call in Step 17.
> 3. If it isn't, stop and tell the owner, as a highlighted line: **"Connect the HighLevel connector to <sub-account> before the test: claude.ai, Settings, Connectors, HighLevel, then pick <sub-account> on HighLevel's sign-in screen."** The owner does this; Claude never signs in. Then list the sub-accounts again.
> 4. Do not send the test through a connector that doesn't reach the Step 11 sub-account. Send it with Claude in Chrome from that sub-account instead, or give the owner the taps.

### Step 17 sub-account check

A text goes out from the SIM assigned to the HighLevel sub-account (location) it is sent from. A HighLevel connection or token reaches one sub-account, which may not be the one this phone's SIM was assigned to in Step 11. Sending from another sub-account uses that sub-account's SIM, so the test goes out from a different phone.

1. Name the sub-account the HighLevel connection reaches (list its locations).
2. Compare it with the sub-account written down in Step 11. Ask the owner if the names differ only slightly.
3. If they match, send through the connection.
4. If they don't, do not send through it. Send from the right sub-account with Claude in Chrome, or give the owner the taps to send it themselves.
5. Before the send, look up the test contact in that sub-account and read its **Send From** field. It must say Automatic. If it names a line (an iMessage, WhatsApp or SIM line), the text goes out from that line instead: ask the owner to clear it, then look it up again.
6. After the send, ask the owner which number the text arrived from. If it is not this phone's number, stop: the Workspace SIM, a user's SIM in Assign SIMs, or the contact's Send From field points somewhere else.

For any by-hand step, give the owner the taps in one short numbered list and wait.

## Phase 3: close out

1. Run the `gateway-health` skill and show the PASS, WARN and FAIL lines.
2. In the dashboard, read the device row: status Active, battery, connection, permissions, last ping. Report anything off.
3. Report which UNTESTED commands worked and which needed the owner's hand, so the next run knows. Include the phone maker, model and Android version, and which Phase 1b rows were needed.
4. Tell the owner to turn USB debugging off.

## Observed on a working phone

On the test phone `package_verifier_user_consent` read `1` while the gateway app was installed and sending. That value is believed to mean Play Protect scanning is on. So treat Step 1 as needed for installing and updating, as the guide says, and do not assume a running gateway means it is off.

## Using Claude in Chrome on the dashboards

- Take a screenshot before and after each change and tell the owner what changed in one line.
- Use the menu names from the guide. If a menu is missing or renamed, stop and ask. Do not explore.
- Never click anything that deletes a device, removes a SIM or disconnects HighLevel.
- Do not open billing pages.
