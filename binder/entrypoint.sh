#!/usr/bin/env bash
set -e

if [ -n "${ROS_DISTRO:-}" ] && [ -f "/opt/ros/${ROS_DISTRO}/setup.bash" ]; then
  set +u
  source "/opt/ros/${ROS_DISTRO}/setup.bash"
  set -u
fi

if [ -f "/opt/cram-venv/bin/activate" ]; then
  set +u
  source "/opt/cram-venv/bin/activate"
  set -u
fi

DISPLAY_NUM="${DISPLAY:-:1}"
DISP_IDX="${DISPLAY_NUM#:}"

if ! pgrep -x "Xvnc" >/dev/null 2>&1; then
  rm -f "/tmp/.X${DISP_IDX}-lock" "/tmp/.X11-unix/X${DISP_IDX}"
  mkdir -p "${HOME}/.vnc"

  if [ ! -x "${HOME}/.vnc/xstartup" ]; then
    cat <<'EOF' > "${HOME}/.vnc/xstartup"
#!/bin/sh
unset SESSION_MANAGER
unset DBUS_SESSION_BUS_ADDRESS
exec dbus-run-session -- startxfce4
EOF
    chmod +x "${HOME}/.vnc/xstartup"
  fi

  vncserver "${DISPLAY_NUM}" \
    -geometry 1280x800 \
    -depth 24 \
    -SecurityTypes None \
    -xstartup "${HOME}/.vnc/xstartup" \
    >/tmp/vnc.log 2>&1 || true

  if ! pgrep -x "Xvnc" >/dev/null 2>&1; then
    cat /tmp/vnc.log >&2 || true
  fi
fi

exec "$@"
