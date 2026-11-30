#!/usr/bin/env bash
set -e

if [ -n "${ROS_DISTRO:-}" ] && [ -f "/opt/ros/${ROS_DISTRO}/setup.bash" ]; then
  set +u
  source "/opt/ros/${ROS_DISTRO}/setup.bash"
  set -u
fi

DISPLAY_NUM="${DISPLAY:-:1}"
DISP_IDX="${DISPLAY_NUM#:}"

if ! pgrep -x "Xvnc" >/dev/null 2>&1; then
  rm -f "/tmp/.X${DISP_IDX}-lock" "/tmp/.X11-unix/X${DISP_IDX}"
  mkdir -p "${HOME}/.vnc"
  vncserver "${DISPLAY_NUM}" \
    -geometry 1280x800 \
    -depth 24 \
    -SecurityTypes None \
    -xstartup /usr/bin/startxfce4 \
    >/tmp/vnc.log 2>&1 || cat /tmp/vnc.log >&2
fi

exec "$@"
