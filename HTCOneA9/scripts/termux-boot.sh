#!/data/data/com.termux/files/usr/bin/sh
# Termux:Boot runs this from ~/.termux/boot/ after Android starts.
termux-wake-lock
sshd
tmux has-session -t main 2>/dev/null || tmux new-session -d -s main
