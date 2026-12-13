#!/usr/bin/env bash
set -e

if [ -f "/opt/ros/${ROS_DISTRO}/setup.bash" ]; then
  # shellcheck disable=SC1090
  source "/opt/ros/${ROS_DISTRO}/setup.bash"
fi

if [ -f "/opt/cram-venv/bin/activate" ]; then
  # shellcheck disable=SC1091
  source "/opt/cram-venv/bin/activate"
fi

exec "$@"
