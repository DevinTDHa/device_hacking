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
| `keep_alive.sh` | Keeps the phone awake. Starts SimpleSSHD (port 8022) and IP Webcam Pro (port 8080) when their port is closed |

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

When charging is off and the camera does not run, the phone uses the power of the charger, and the battery keeps its level.
With the camera on and the cable in a computer, the battery drained at 0 to 280 mA, because the phone takes only about 300 mA from that port. Use a wall charger for permanent use.
The original configuration is in `/data/adb/vr25/acc-data/config.before-fix.txt`.

## IP camera

The phone uses IP Webcam Pro 1.14.14, because Android IP Camera needs Android 7 and this phone has Android 6.0.1.

| Address | Content |
|---|---|
| `rtsp://iot-htc10:8080/h264_pcm.sdp` | H.264 video at 1280x720 with sound |
| `http://iot-htc10:8080/shot.jpg` | One JPEG image |
| `http://iot-htc10:8080/` | Web page with the camera controls |

The camera has no login. Everyone on the home network can watch and listen, so do not forward its port to the internet.

- If Android says that the app is not installed, it is disabled. Run `pm enable com.pas.webcam.pro` as root.
- HTC blocks the start at boot of this app. The log shows `Appop Denial` for `BOOT_COMPLETED`, so `keep_alive.sh` starts the camera.
- To pause the camera, create the file `/data/dha/camera_off` and stop the server in the app. Without this file, the camera starts again in about 30 seconds.
- Pause the camera before you use `scripts/timelapse.py`, because both need the same camera.

## Tests on 2026-12-26

| Test | Result |
|---|---|
| ACC stops the charge above the limit | Passed at 79% |
| ACC starts the charge again | Passed with a temporary limit of 85% to 90% |
| Restart without touching the phone | SSH opened after 77 seconds, the camera after 113 seconds, and ACC ran |
| SSH stopped on purpose | Open again after 37 seconds |
| RTSP over Wi-Fi, two tests of 38 and 23 seconds | No disconnects, 11 to 13 frames per second, 0.5 to 0.6 Mbit/s, battery at 31 °C |
