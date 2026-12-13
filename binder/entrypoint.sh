#!/usr/bin/env bash
set -e

NB_USER="${NB_USER:-jovyan}"
NB_UID="${NB_UID:-1000}"
NB_GID="${NB_GID:-100}"
DISP="${DISPLAY:-:1}"
DISP_NUM="${DISP#:}"
HOME_DIR="/home/${NB_USER}"
VNC_DIR="${HOME_DIR}/.vnc"
XSTARTUP="${VNC_DIR}/xstartup"

# If launched as root, ensure permissions/ownership are clean and drop to NB_USER
if [ "$(id -u)" = "0" ]; then
  mkdir -p "${VNC_DIR}" "/tmp/.X11-unix"
  chown -R "${NB_UID}:${NB_GID}" "${VNC_DIR}" "${HOME_DIR}/work" 2>/dev/null || true
  chmod 0700 "${VNC_DIR}"
  chmod g-s "${VNC_DIR}" 2>/dev/null || true
  chmod 1777 /tmp/.X11-unix 2>/dev/null || true

  if command -v runuser >/dev/null 2>&1; then
    exec runuser -u "${NB_USER}" -- env HOME="${HOME_DIR}" USER="${NB_USER}" LOGNAME="${NB_USER}" DISPLAY="${DISP}" /entrypoint.sh "$@"
  elif command -v su >/dev/null 2>&1; then
    exec su -s /bin/bash "${NB_USER}" -c '
      export HOME="$1" USER="$2" LOGNAME="$2" DISPLAY="$3"
      shift 3
      exec /entrypoint.sh "$@"
    ' _ "${HOME_DIR}" "${NB_USER}" "${DISP}" "$@"
  fi
fi

export HOME="${HOME:-${HOME_DIR}}"
export USER="${USER:-${NB_USER}}"
export LOGNAME="${LOGNAME:-${NB_USER}}"
export DISPLAY="${DISP}"

if [ -n "${ROS_DISTRO:-}" ] && [ -f "/opt/ros/${ROS_DISTRO}/setup.bash" ]; then
  # shellcheck disable=SC1090
  source "/opt/ros/${ROS_DISTRO}/setup.bash"
fi

if [ -f "/opt/cram-venv/bin/activate" ]; then
  # shellcheck disable=SC1091
  source "/opt/cram-venv/bin/activate"
fi

mkdir -p "${VNC_DIR}"
chmod 0700 "${VNC_DIR}"
chmod g-s "${VNC_DIR}" 2>/dev/null || true

if [ ! -x "${XSTARTUP}" ]; then
  cat <<'EOF' > "${XSTARTUP}"
#!/bin/sh
unset SESSION_MANAGER
unset DBUS_SESSION_BUS_ADDRESS
exec dbus-run-session -- startxfce4
EOF
  chmod 0755 "${XSTARTUP}"
fi

rm -f "/tmp/.X${DISP_NUM}-lock" "/tmp/.X11-unix/X${DISP_NUM}"

if command -v vncserver >/dev/null 2>&1; then
  vncserver "${DISP}" \
    -geometry 1280x800 \
    -depth 24 \
    -SecurityTypes None \
    -xstartup "${XSTARTUP}" \
    >/tmp/vnc.log 2>&1 || true
fi

if ! pgrep -x "Xvnc" >/dev/null 2>&1 && command -v Xvnc >/dev/null 2>&1; then
  Xvnc "${DISP}" \
    -geometry 1280x800 \
    -depth 24 \
    -SecurityTypes None \
    -localhost \
    >/tmp/vnc.log 2>&1 &
  sleep 1
  DISPLAY="${DISP}" "${XSTARTUP}" >/tmp/xstartup.log 2>&1 &
fi

exec "$@"
