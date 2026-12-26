# HTC One A9 (A9u, 2PQ9100)

Goal: keep the stock HTC firmware, get root with Magisk, and run three things without attention:

- ACC, which limits battery charging
- tmux and an SSH server, which start at boot
- IP camera software with live video at 720p or higher

## Status

| Step | State on 2026-12-26 |
|---|---|
| 1. Prepare the phone | Done |
| 2. Get the unlock key | Done. `Unlock_code.bin` is in `rooting/` |
| 3. Unlock the bootloader | Done. It was already unlocked, and the key erased nothing |
| 4. Flash TWRP and save the stock boot image | Done, with TWRP 3.3.1 |
| 5. Install Magisk | Done. Root works |
| 6. Install ACC | Works and starts at boot. A full cycle from 50% to 40% and back is not seen yet |
| 7. Termux, tmux, SSH | Done. SSH opened 106 seconds after an untouched restart |
| 8. IP camera | Works at 1280x720 through RTSP and starts at boot. A test longer than two minutes is still open |

> [!WARNING]
> HTCdev closes on December 31, 2026. It is the official source of the unlock key.
> Keep a second copy of `Unlock_code.bin`, because you cannot get it again after that date.

## To do

- [x] Get `Unlock_code.bin` from HTCdev before December 31, 2026 (step 2)
- [ ] Copy `Unlock_code.bin` and `stock/boot.img` to a second location
- [x] Unlock the bootloader (step 3)
- [x] Save the stock boot image (step 4)
- [x] Install Magisk and finish its app setup (step 5)
- [x] Allow root for the shell in Magisk (step 5)
- [x] Install ACC and find a charging switch that works (step 6)
- [ ] Make sure that ACC starts charging at 40% and stops at 50% (step 6)
- [x] Start ACC at boot. Magisk does this through the ACC module
- [x] Start the Termux SSH server and tmux at boot (step 7)
- [x] Install the IP camera and enable Start on Boot (step 8)
- [x] Set the video to at least 720p. The default gives 640x640 (step 8)
- [ ] Do a long RTSP test at 720p, and record the heat and the pauses (step 8)
- [x] Do the restart test below. The camera, SSH, tmux, and ACC all came back in less than two minutes
- [ ] Find the cause of the Wi-Fi pauses on the computer (step 8)
- [ ] In a separate project, set up a page that shows several phones and IP cameras. go2rtc is a candidate, because browsers cannot play RTSP

Restart test: restart the phone and do not touch it. After two minutes, run these commands from the computer:

```sh
ssh -p 8022 <phone-ip> tmux ls      # shows the session "main"
adb shell "su -c 'acc -D'"          # shows that the ACC daemon runs
curl -k -I https://<phone-ip>:4444  # shows that the camera server answers
```

## Device facts

| Property | Value |
|---|---|
| TWRP codename | `hiae` |
| Product, MID, CID | `htc_hiaeuhl`, `2PQ910000`, `HTC__034` |
| Firmware | Android 7.0, `2.17.401.2`, February 2017 patch |
| Chip | Snapdragon 617, `arm64`, 2 GB RAM |
| Data partition | Encrypted (block encryption) |
| Network name | `iot-htca9`, with a permanent IP address. Use it for `<phone-ip>` in this guide |

### How to read the lock state

`ro.boot.verifiedbootstate=orange` is correct on this phone: the bootloader is unlocked.
Ignore the error from `fastboot boot`. It says `unlock device to use this command`, but it also fails on the unlocked phone.
Start TWRP from the recovery partition instead.

### The phone has two fastboot modes

| Mode | Command to enter | Token command |
|---|---|---|
| Bootloader | `adb reboot bootloader` | Fails with `unknown command` |
| Download | `adb reboot download` | Works, and `fastboot flash` works |

### Problems found on 2026-12-26

- TWRP 3.7.0 did not start. The phone went back to Android with `ro.boot.resetreason=exception`. TWRP 3.3.1 starts.
- `fastboot` 37.0.3 stopped at `Fetching super` when it flashed the unlock key. Version 28.0.3 works.
- TWRP 3.3.1 does not mount the encrypted `/data` partition. The Magisk install does not need it.
- The phone restarted one time while `adb pull` read the boot partition directly. A copy through `/tmp` worked.

## Files

All paths start at `HTCOneA9/rooting/`. Git ignores the images, the APK files, the token, and the unlock key.

| File | Source | Check |
|---|---|---|
| `images/twrp-3.3.1-0-hiae.img` | <https://dl.twrp.me/hiae/> | SHA-256 matches the published value |
| `../../RedmiNote8/rooting/avb/magisk-v30.7.zip` | [Magisk v30.7](https://github.com/topjohnwu/Magisk/releases/tag/v30.7) | SHA-256 matches the published value |
| `images/acc_v2023.10.16.zip` | [ACC releases](https://github.com/VR-25/acc/releases) | No published hash. The zip test passes |
| `apps/com.termux_1002.apk` | [F-Droid](https://f-droid.org/en/packages/com.termux/) | Signature not checked |
| `apps/com.termux.boot_1000.apk` | [F-Droid](https://f-droid.org/en/packages/com.termux.boot/) | Signature not checked |

## Procedure

Run all commands from `HTCOneA9/rooting/`. `adb` comes from Homebrew.
Use `fastboot` 28.0.3 from [Google](https://dl.google.com/android/repository/platform-tools_r28.0.3-darwin.zip) for the flash commands.

### 1. Prepare the phone

1. Copy your data off the phone, because the unlock erases everything.
2. Remove all Google accounts.
3. In Developer options, enable USB debugging and OEM unlocking.
4. Charge the phone to at least 50%.

### 2. Get the unlock key

This step does not erase the phone.

```sh
adb reboot download
fastboot oem get_identifier_token 2>&1 | tee token-raw.txt
fastboot reboot
```

1. Sign in at <https://www.htcdev.com/bootloader/> and select HTC One A9.
2. Open `token-raw.txt` and copy the token, from the `Identifier Token Start` line to the `Identifier Token End` line.
3. Remove the `(bootloader) ` text at the start of each line, and submit the token.
4. Save `Unlock_code.bin` from the email in `rooting/`, and copy it to a second location.

### 3. Unlock the bootloader

> [!CAUTION]
> On a locked phone, this step erases all data.

```sh
adb reboot download
fastboot flash unlocktoken Unlock_code.bin
```

If the phone shows a question, select Yes. If it erases its data, enable USB debugging again after the restart.

### 4. Flash TWRP and save the stock boot image

TWRP is a custom recovery, a small system that installs other software. This step replaces the stock recovery, and there is no backup of it.

```sh
adb reboot download
fastboot flash recovery images/twrp-3.3.1-0-hiae.img
fastboot reboot
```

Wait until Android starts fully. Then start TWRP and copy the boot image:

```sh
adb reboot recovery
mkdir -p stock
adb shell dd if=/dev/block/bootdevice/by-name/boot of=/tmp/boot.img bs=1048576
adb shell sha256sum /tmp/boot.img /dev/block/bootdevice/by-name/boot
adb pull /tmp/boot.img stock/boot.img
shasum -a 256 stock/boot.img
```

If the three hashes are not the same, stop. The hash of the stock image from firmware `2.17.401.2` is
`32ef59e1353791b0697096df1e137712e3a053e0f6325679a4a9c1e252cfde54`.

### 5. Install Magisk

In TWRP, run:

```sh
adb push ../../RedmiNote8/rooting/avb/magisk-v30.7.zip /tmp/magisk.zip
adb shell twrp install /tmp/magisk.zip
adb reboot
```

After Android starts, install the app:

```sh
adb install -r ../../RedmiNote8/rooting/avb/Magisk-v30.7.apk
```

Open the Magisk app. When it shows "Requires additional setup", select OK > Next > Direct install > Let's go > Reboot.
Keep the default options, because `/data` is encrypted.

Then run this command, and tap Grant on the phone in ten seconds or less. An answer with `uid=0` shows that root works:

```sh
adb shell su -c id
```

If the phone does not start, enter download mode and restore the stock boot image:

```sh
fastboot flash boot stock/boot.img
```

### 6. Install ACC

```sh
adb push images/acc_v2023.10.16.zip /data/local/tmp/acc.zip
adb shell "su -c 'magisk --install-module /data/local/tmp/acc.zip'"
adb reboot
```

> [!CAUTION]
> Without the plugin below, ACC crashes the kernel and the phone restarts when charging starts.

ACC writes default values to every `*/input_current*` and `*/current_max` file. At least one of them has no write function in the HTC kernel.
The crash log shows `Kernel panic - not syncing: accd.sh PC:0x0 LR:power_supply_store_property`. The plugin `acc/ctrl-files.sh` stops these writes:

```sh
adb push ../acc/ctrl-files.sh /data/local/tmp/ctrl-files.sh
adb shell "su -c 'cp /data/local/tmp/ctrl-files.sh /data/adb/vr25/acc-data/plugins/'"
```

Then set the limits for a phone that is always plugged in:

```sh
adb shell "su -c 'acc -s \"s=battery/charger_control 1 0 --\"'"
adb shell "su -c 'acc -s pc=50 rc=40 aiapc=true mt=45 rt=40 dp=+; sync'"
adb reboot
```

| Setting | Value | Reason |
|---|---|---|
| `pc`, `rc` | 50, 40 | Charging stops at 50% and starts again at 40%. High charge ages a battery that is always plugged in |
| `mt`, `rt` | 45, 40 | Charging stops at 45 °C and starts again at 40 °C |
| `aiapc` | `true` | Do not use `false`. It makes ACC try all switches and then leave the charging on |
| `dp` | `+` | The phone reports `Full` while it still charges. This setting makes ACC read the current instead. Negative means charging |
| `s` | `battery/charger_control 1 0 --` | With this switch off, the battery drains slowly while the charger is connected, so it falls to the limit by itself |

[Battery University](https://batteryuniversity.com/article/bu-808-how-to-prolong-lithium-based-batteries) estimates 96% capacity after one year at 40% charge and 25 °C, and 80% at full charge.

Do not use `acc -t` or `acc -D restart` through `adb`. On 2026-12-26 the switch test ended early, the daemon stopped, and an old lock file stayed.
A restart of the phone clears the lock file.

If the phone restarts again and again, turn ACC off:

```sh
adb shell "su -c 'touch /data/adb/modules/acc/disable; sync'"
adb reboot
```

### 7. Start tmux and SSH at boot

```sh
adb install apps/com.termux_1002.apk
adb install apps/com.termux.boot_1000.apk
adb push ../scripts/termux-boot.sh /sdcard/Download/
```

1. Open Termux and wait until its setup ends. Then open Termux:Boot one time, because Android does not run it at boot before that.
2. Exclude both apps from battery optimization:

```sh
adb shell "su -c 'dumpsys deviceidle whitelist +com.termux +com.termux.boot'"
```

3. In Termux, run these commands. Without the upgrade, `ssh` fails with `library "libcrypto.so.4" not found`.

```sh
pkg update && pkg upgrade && pkg install tmux openssh
termux-setup-storage
mkdir -p ~/.termux/boot ~/.ssh
cp ~/storage/downloads/termux-boot.sh ~/.termux/boot/
chmod 700 ~/.termux/boot ~/.termux/boot/termux-boot.sh ~/.ssh
```

4. Add your public key to `~/.ssh/authorized_keys`, and run `chmod 600` on that file.
5. Put these lines at the top of `$PREFIX/etc/ssh/sshd_config`:

```text
PasswordAuthentication no
KbdInteractiveAuthentication no
```

6. Restart the phone, wait two minutes, and connect with `ssh -p 8022 <phone-ip>`. Then run `tmux attach -t main`.

If you change Termux files as root through `adb`, repair the owner and the security label afterward. If you do not, the app cannot write to them:

```sh
adb shell "su -c 'chown -hR 10129:10129 /data/data/com.termux/files'"
adb shell "su -c 'chcon -hR u:object_r:app_data_file:s0:c512,c768 /data/data/com.termux/files'"
```

The number `10129` is the Termux user ID on this phone. A new install of Termux can change it.

Do not set a PIN that Android asks for before it starts, because nothing runs until someone enters it.

### 8. Install the IP camera

The app is [Android IP Camera](https://f-droid.org/en/packages/com.github.digitallyrefined.androidipcamera/) 0.24.0 from F-Droid.

```sh
adb install -r apps/com.github.digitallyrefined.androidipcamera_240.apk
adb shell pm grant com.github.digitallyrefined.androidipcamera android.permission.CAMERA
adb shell pm grant com.github.digitallyrefined.androidipcamera android.permission.WRITE_EXTERNAL_STORAGE
adb shell pm grant com.github.digitallyrefined.androidipcamera android.permission.READ_EXTERNAL_STORAGE
adb shell dumpsys deviceidle whitelist +com.github.digitallyrefined.androidipcamera
```

The app does not start without the storage permission. It works without the microphone permission.

1. Open the app and set a username and a password. Without them, the server answers `403`.
2. Enable Start on Boot and the RTSP server, and set the resolution to 1280x720.
3. Restart the phone and open `https://<phone-ip>:4444`. The browser shows a warning, because the phone made its own certificate.

| Path | Content |
|---|---|
| `rtsps://<phone-ip>:8554/live` | H.264 stream over RTSP, a standard camera protocol. Use this one |
| `/video/h264` | H.264 stream over HTTPS |
| `/video/mjpeg` | MJPEG stream for a browser page |
| `/video/snapshot` | One JPEG image |
| `/info.json`, `/control/status` | Settings, temperature, and viewers |

Use RTSP for continuous video. The `/video/h264` path disconnects the viewer when the network pauses for about one second.
The app log then shows `H.264 client disconnected because its network writer stalled`. RTSP holds more frames and skips ahead after a longer pause.

| Test on 2026-12-26, 1280x720 | Result |
|---|---|
| `/video/h264` over Wi-Fi, 8 minutes | 7 disconnects, battery at 32 °C |
| `/video/h264` over USB, 2 minutes | No disconnects |
| RTSP over Wi-Fi, 110 seconds | No disconnects, longest pause 1.2 seconds, 24 frames per second, 5.6 Mbit/s |

The pauses probably come from the Wi-Fi of the computer that received the video. During the RTSP test, its slowest ping to the router took 998 ms.
The slowest ping from the phone took 13 ms.

The certificate is self-signed, so `ffmpeg` needs the option `-tls_verify 0`.

Do not use the OpenTunnel remote access of the app. A change of the settings can stop a running stream.

## Security

The last security patch is from February 2017. Keep the phone on the home network, and do not forward its ports to the internet.
Do not lock the bootloader while Magisk or TWRP is installed.

## Alternative: a custom ROM

The stock firmware meets the goal, so a custom ROM is only a fallback.

- [LineageOS 19.1](https://xdaforums.com/t/rom-12l-unofficial-hiae-lineageos-19-1-stable.4392151/) had no download mirrors on 2026-12-26.
- [/e/OS 2.6.3](https://community.e.foundation/t/unofficial-build-htc-one-a9-hiae-for-e-os-s/65004) is a fork of LineageOS. Its SHA-256 is `af832444435d6809b47d41529e813ebf07dceb61a2ed2e92808ee9a5beabdc59`.
