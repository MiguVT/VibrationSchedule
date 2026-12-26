# Vibration Schedule

KernelSU/BakaSU module that turns vibration off during a daily time window and restores it afterwards. Default is 22:00 to 08:00, configurable from a small WebUI.

## How it works

The module sets Android's `Settings.System.VIBRATE_ON` to `0` during the window and restores the previous value when it ends. With `VIBRATE_ON=0`, `VibratorManagerService` ignores vibration requests for all normal usages (calls, notifications, haptics, keyboard, alarms). Accessibility usage remains allowed by Android.

A background script checks the schedule with `sleep` capped at 5 minutes and wakes exactly at the next boundary when it is close. It only writes a setting when the state changes, so CPU use is negligible.

## Install

1. Download `vibschedule-v1.0.0.zip` from Releases, or build it with `./build.sh`.
2. Install it in BakaSU Manager and reboot.
3. Open the module WebUI from BakaSU Manager.

WebUI preview (simulated in the browser): https://miguvt.github.io/VibrationSchedule/

## WebUI

- Toggle the schedule on or off.
- Set the off time and on time (`HH:MM`).
- If the off time is later than the on time, the window crosses midnight.
- Saving applies the new schedule immediately.

If the schedule is disabled or the module is removed while vibration is off, the saved previous value is restored. `uninstall.sh` also restores it on removal.

## Files

- `common.sh`: shared schedule and settings logic.
- `vibctl`: CLI used by the WebUI (`get`, `set`, `apply`).
- `daemon.sh`: background scheduler started by `service.sh`.
- `service.sh`: module boot script.
- `uninstall.sh`: restores vibration and removes data on module removal.
- `webroot/index.html`: WebUI.

State and config live in `/data/adb/vibschedule`.
