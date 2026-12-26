# HTC Desire 10 Lifestyle

Scripts should be in folder `/data/dha`.

## How to root

1. Unlock bootloader, so that we can flash custom firmware
   - https://xdaforums.com/t/guide-how-to-root-htc-desire-10-lifestyle.3651832/
   - needs to go through HTC Dev portal thing
2. Install TWRP https://twrp.me/htc/htcdesire10lifestyle.html
3. Flash Latest SuperSU with TWRP
   - https://chainfire.eu/articles/995/SuperSU_v2.82-SR5_and_suhide_v1.09_released

## Initializing Scripts: Light Init.d

- https://f-droid.org/en/packages/x1125io.initdlight/
- Folder: `/data/data/x1125io.initdlight/files`
- Copy the scripts from `src/lightinitd/` to this folder with owner `root` and mode `0775`.

| Script | Function |
|---|---|
| `acc.sh` | Starts ACC, which limits battery charging |
| `keep_alive.sh` | Keeps the phone awake, and starts SimpleSSHD again when port 8022 closes |

The phone answers at `iot-htc10`. Without `keep_alive.sh`, it slept for 48 of 53 minutes on 2026-12-26. During that time, SSH does not answer and ACC does not watch the battery.

## ACC

ACC 2023.10.16 stops charging at 50% and starts again at 40%. It also stops at 45 °C and starts again at 40 °C.

Until 2026-12-26, ACC ran but never stopped the charge. It read the current from `bms/current_now`, which gives the error `No data available` on this phone.
ACC then used the state "Idle" and did not turn charging off. With `battStatusWorkaround=false`, ACC uses the battery status instead, and this status is correct.

Install the plugin before you change the configuration. The phone restarted one time when ACC stopped the charge without the plugin. The log does not show the cause.

1. Copy `src/acc/ctrl-files.sh` to `/data/adb/vr25/acc-data/plugins/`.
2. Run these commands as root on the phone:

```sh
/dev/acca --set battStatusWorkaround=false discharge_polarity=+ charging_switch="battery/charger_control 1 0 --"
/dev/acca --set pause_capacity=50 resume_capacity=40 max_temp=45 resume_temp=40
sync
```

The `sync` command is necessary, because a crash can delete a configuration that is not on the disk yet.

When charging is off and the cable is connected, the phone uses the power of the charger. The battery then keeps its level and does not fall to 50% by itself.
To get to 50%, disconnect the charger until the battery reaches that level.
The original configuration is in `/data/adb/vr25/acc-data/config.before-fix.txt`.

## Tests on 2026-12-26

| Test | Result |
|---|---|
| ACC stops the charge above the limit | Passed at 79% |
| ACC starts the charge again | Passed with a temporary limit of 85% to 90% |
| Restart without touching the phone | SSH opened after 76 seconds, and ACC ran |
| SSH stopped on purpose | Open again after 37 seconds |
| IP Webcam Pro after a restart | Did not start |
