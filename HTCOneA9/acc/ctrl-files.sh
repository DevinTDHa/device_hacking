# ACC plugin for the HTC One A9. Copy to /data/adb/vr25/acc-data/plugins/ctrl-files.sh
# ACC writes default values to every */input_current* and */current_max file when charging starts.
# At least one of them has no write function in the HTC kernel, and the write causes a kernel panic.
# This empty list stops those writes. The path must not exist.
ls_curr_ctrl_files() {
  echo none/none
}
