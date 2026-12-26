# Vibration Schedule

KernelSU/BakaSU module that turns vibration off during a daily time window and restores it afterwards. Default is 22:00 to 08:00, configurable from a small WebUI.

## How it works

The module sets Android's `Settings.System.VIBRATE_ON` to `0` during the window and restores the previous value when it ends. With `VIBRATE_ON=0`, `VibratorManagerService` ignores vibration requests for all normal usages (calls, notifications, haptics, keyboard, alarms). Accessibility usage remains allowed by Android.

A background script sleeps up to 5 minutes per check and wakes at the next boundary when it is closer. It only runs `settings` when entering or leaving the window, or when the WebUI saves, so it does not spawn `settings` while idle. When the schedule is disabled it checks once per hour.

The module uses the standard KernelSU/BakaSU layout (`module.prop`, `service.sh`, `webroot`) with no system mounts, so no metamodule is needed.

## Install

1. Download `vibschedule-v1.0.0.zip` from Releases, or build it with `./build.sh`.
2. Install the zip in BakaSU Manager and reboot.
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
- `docs/`: browser preview generated from the WebUI with `./build-preview.sh`.

State and config live in `/data/adb/vibschedule`.
