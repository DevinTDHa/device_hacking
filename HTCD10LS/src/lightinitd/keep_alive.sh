#!/system/bin/sh
# Keeps the phone awake, and starts SimpleSSHD again when port 8022 (hex 1F56) does not listen.
# In deep sleep, SSH does not answer and ACC does not watch the battery.

echo keep_alive > /sys/power/wake_lock

(
  while true; do
    sleep 60
    cat /proc/net/tcp /proc/net/tcp6 | grep -q ':1F56 [0-9A-F]*:0000 0A' ||
      am broadcast -a org.galexander.sshd.START -n org.galexander.sshd/.StartReceiver
  done
) > /dev/null 2>&1 < /dev/null &
