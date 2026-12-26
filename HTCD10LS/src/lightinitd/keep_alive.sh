#!/system/bin/sh
# Keeps the phone awake, and starts these services again when their port does not listen:
#   SimpleSSHD, port 8022 (hex 1F56)
#   IP Webcam Pro, port 8080 (hex 1F90). HTC blocks its own start at boot.
# To pause the camera, create the file /data/dha/camera_off.
# In deep sleep, SSH does not answer and ACC does not watch the battery.

echo keep_alive > /sys/power/wake_lock

listens() {
  cat /proc/net/tcp /proc/net/tcp6 | grep -q ":$1 [0-9A-F]*:0000 0A"
}

(
  while true; do
    sleep 30
    listens 1F56 || am broadcast -a org.galexander.sshd.START -n org.galexander.sshd/.StartReceiver
    [ -f /data/dha/camera_off ] || listens 1F90 ||
      am start -a android.intent.action.RUN -n com.pas.webcam.pro/com.pas.webcam.Rolling
  done
) > /dev/null 2>&1 < /dev/null &
