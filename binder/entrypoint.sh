#!/usr/bin/env bash
set -e

NB_USER="${NB_USER:-jovyan}"
NB_UID="${NB_UID:-1000}"
NB_GID="${NB_GID:-100}"
DISP="${DISPLAY:-:1}"
HOME_DIR="/home/${NB_USER}"
VNC_DIR="${HOME_DIR}/.vnc"
XSTARTUP="${VNC_DIR}/xstartup"
XSTARTUP_TURBOVNC="${VNC_DIR}/xstartup.turbovnc"
XSTARTUP_TARGET="${JUPYTER_REMOTE_DESKTOP_PROXY_XSTARTUP:-${XSTARTUP}}"
LAUNCHER_SCRIPT="${LAUNCHER_SCRIPT:-${HOME_DIR}/work/launcher.py}"

# If launched as root, ensure permissions/ownership are clean and drop to NB_USER
if [ "$(id -u)" = "0" ]; then
  mkdir -p "${VNC_DIR}" "/tmp/.X11-unix"
  chown -R "${NB_UID}:${NB_GID}" "${HOME_DIR}" 2>/dev/null || true
  chmod 0700 "${VNC_DIR}"
  chmod g-s "${VNC_DIR}" 2>/dev/null || true
  chmod 1777 /tmp/.X11-unix 2>/dev/null || true

  if command -v runuser >/dev/null 2>&1; then
    exec runuser -u "${NB_USER}" -- env \
      HOME="${HOME_DIR}" \
      USER="${NB_USER}" \
      LOGNAME="${NB_USER}" \
      DISPLAY="${DISP}" \
      JUPYTER_REMOTE_DESKTOP_PROXY_XSTARTUP="${XSTARTUP_TARGET}" \
      LAUNCHER_SCRIPT="${LAUNCHER_SCRIPT}" \
      /entrypoint.sh "$@"
  elif command -v su >/dev/null 2>&1; then
    exec su -s /bin/bash "${NB_USER}" -c '
      export HOME="$1" USER="$2" LOGNAME="$2" DISPLAY="$3" JUPYTER_REMOTE_DESKTOP_PROXY_XSTARTUP="$4" LAUNCHER_SCRIPT="$5"
      shift 5
      exec /entrypoint.sh "$@"
    ' _ "${HOME_DIR}" "${NB_USER}" "${DISP}" "${XSTARTUP_TARGET}" "${LAUNCHER_SCRIPT}" "$@"
  fi
fi

export HOME="${HOME:-${HOME_DIR}}"
export USER="${USER:-${NB_USER}}"
export LOGNAME="${LOGNAME:-${NB_USER}}"
export DISPLAY="${DISP}"
export JUPYTER_REMOTE_DESKTOP_PROXY_XSTARTUP="${XSTARTUP_TARGET}"

set +u
if [ -n "${ROS_DISTRO:-}" ] && [ -f "/opt/ros/${ROS_DISTRO}/setup.bash" ]; then
  # shellcheck disable=SC1090
  source "/opt/ros/${ROS_DISTRO}/setup.bash"
fi

if [ -f "/opt/cram-venv/bin/activate" ]; then
  # shellcheck disable=SC1091
  source "/opt/cram-venv/bin/activate"
fi
set -u

mkdir -p "${VNC_DIR}"
chmod 0700 "${VNC_DIR}"
chmod g-s "${VNC_DIR}" 2>/dev/null || true

if ! pgrep -x "Xvnc" >/dev/null 2>&1; then
  rm -f /tmp/.X1-lock /tmp/.X11-unix/X1 2>/dev/null || true
fi

cat <<'EOF' > "${XSTARTUP}"
#!/bin/sh
unset SESSION_MANAGER
unset DBUS_SESSION_BUS_ADDRESS
exec dbus-run-session -- startxfce4
EOF
cp "${XSTARTUP}" "${XSTARTUP_TURBOVNC}"
chmod 0755 "${XSTARTUP}" "${XSTARTUP_TURBOVNC}"

if [ -f "${LAUNCHER_SCRIPT}" ]; then
  python3 "${LAUNCHER_SCRIPT}" --check || true
fi

exec "$@"
