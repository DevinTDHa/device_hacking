# ACC plugin for the HTC Desire 10 lifestyle. Copy to /data/adb/vr25/acc-data/plugins/ctrl-files.sh
# ACC writes default values to every */input_current* and */current_max file when charging starts.
# On the HTC One A9, one of these writes causes a kernel panic, and this phone has similar kernel files.
# This empty list stops those writes. The path must not exist.
ls_curr_ctrl_files() {
  echo none/none
}
