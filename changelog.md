Vibration Schedule v1.0.1.

- Simplified WebUI: plain settings screen with schedule toggle, off/on time fields, status line and Save button.
- Same scheduler and settings behavior as v1.0.0. It still uses `Settings.System.VIBRATE_ON` and restores the previous value when the window ends, the schedule is disabled, or the module is removed.
- No system mounts, no metamodule, no wakelocks. `settings` only runs on transitions or saves.
- WebUI preview: https://miguvt.github.io/VibrationSchedule/

Install `vibschedule-v1.0.1.zip` in BakaSU Manager and reboot. Requires a KernelSU-based manager with WebUI support.

