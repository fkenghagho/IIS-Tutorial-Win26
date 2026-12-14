FROM intel4coro/jupyter-ros2:jazzy-py3.12

ENV DEBIAN_FRONTEND=noninteractive \
    NB_USER=jovyan \
    NB_UID=1000 \
    NB_GID=100 \
    ROS_DISTRO=jazzy

ENV ROS_PATH=/opt/ros/${ROS_DISTRO} \
    ROS_ROOT=${ROS_PATH}/share/ros \
    LANG=en_US.UTF-8 \
    LC_ALL=en_US.UTF-8 \
    MUJOCO_GL=osmesa \
    PIP_NO_CACHE_DIR=1 \
    UV_NO_CACHE=1 \
    JUPYTER_REMOTE_DESKTOP_PROXY_XSTARTUP=/home/jovyan/.vnc/xstartup \
    PATH=/opt/cram-venv/bin:/home/jovyan/.local/bin:${PATH}

# --- Install extra system libraries (Graphviz, MuJoCo OSMesa/X11/Qt) & optional ROS packages --- #
USER root
RUN apt-get update && apt-get install -y --no-install-recommends \
        graphviz \
        libgraphviz-dev \
        libosmesa6-dev \
        libgl1 \
        libxcb-cursor0 \
        nodejs \
        npm \
        ros-${ROS_DISTRO}-cartographer \
        ros-${ROS_DISTRO}-dynamixel-sdk \
        ros-${ROS_DISTRO}-slam-toolbox \
        ros-${ROS_DISTRO}-urdf-launch \
        ros-${ROS_DISTRO}-urdf-tutorial \
        ros-${ROS_DISTRO}-turtle-tf2-py \
        ros-${ROS_DISTRO}-tf2-tools \
        ros-${ROS_DISTRO}-tf-transformations \
    && rm -f /usr/share/xsessions/gnome.desktop /usr/share/xsessions/gnome-xorg.desktop /usr/share/xsessions/ubuntu.desktop \
    && mkdir -p /opt/install /opt/cram-venv /home/${NB_USER}/src /home/${NB_USER}/work /home/${NB_USER}/.cache \
    && chown -R ${NB_UID}:${NB_GID} /opt/install /opt/cram-venv /home/${NB_USER} \
    && rm -rf /var/lib/apt/lists/*

# --- Install uv and notebook helpers in base environment --- #
USER ${NB_USER}
RUN pip install --no-cache-dir \
        uv \
        sidecar \
        lark \
        jupyter-remote-desktop-proxy \
        jupyter-server-proxy \
        websockify

# --- Clone and install cognitive_robot_abstract_machine monorepo + Jupyter desktop proxy in cram-venv --- #
WORKDIR /home/${NB_USER}/src
RUN git clone --recursive https://github.com/fkenghagho/cognitive_robot_abstract_machine.git

WORKDIR /home/${NB_USER}/src/cognitive_robot_abstract_machine
RUN uv venv --seed /opt/cram-venv \
    && VIRTUAL_ENV=/opt/cram-venv uv sync --active --no-dev \
    && uv pip install --python /opt/cram-venv/bin/python --no-cache-dir \
        xacro \
        ipykernel \
        jupyterlab \
        jupyter-server-proxy \
        jupyter-remote-desktop-proxy \
        websockify \
        ipywidgets \
        jupyter-resource-usage \
        jupyterlab-git \
        jupyter_offlinenotebook \
        sidecar \
    && /opt/cram-venv/bin/python -m ipykernel install --user --name cram-venv --display-name "Python (cram-venv)" \
    && /opt/cram-venv/bin/jupyter server extension enable --py jupyter_server_proxy --sys-prefix \
    && /opt/cram-venv/bin/jupyter server extension enable --py jupyter_remote_desktop_proxy --sys-prefix

# --- Build and copy prebuilt JupyterLab auto-open Desktop extension --- #
COPY --chown=${NB_USER}:${NB_GID} binder/desktop-autostart /tmp/desktop-autostart
RUN cd /tmp/desktop-autostart \
    && npm install \
    && PATH="/opt/cram-venv/bin:${PATH}" npm run build \
    && mkdir -p /opt/cram-venv/share/jupyter/labextensions/desktop-autostart \
    && cp -r /tmp/desktop-autostart/desktop_autostart/labextension/* /opt/cram-venv/share/jupyter/labextensions/desktop-autostart/ \
    && rm -rf /tmp/desktop-autostart /home/${NB_USER}/.npm

# --- Copy course notebooks, launcher, and entrypoint --- #
WORKDIR /home/${NB_USER}/work
COPY --chown=${NB_USER}:${NB_GID} ./ /home/${NB_USER}/work/
COPY --chown=${NB_USER}:${NB_GID} binder/launcher.py /home/${NB_USER}/work/launcher.py

# --- Auto-open Desktop Sidecar when an IPython kernel starts --- #
RUN mkdir -p /home/${NB_USER}/.ipython/profile_default/startup \
    && printf '%s\n' \
        'import sys' \
        'from pathlib import Path' \
        'for _p in (Path("/home/'"${NB_USER}"'/work/binder"), Path("/home/'"${NB_USER}"'/work")):' \
        '    if (_p / "launcher.py").is_file() and str(_p) not in sys.path:' \
        '        sys.path.insert(0, str(_p))' \
        'try:' \
        '    from launcher import open_desktop_sidecar' \
        '    open_desktop_sidecar()' \
        'except Exception as _exc:' \
        '    print(f"[startup] Desktop sidecar skipped: {_exc}")' \
        > /home/${NB_USER}/.ipython/profile_default/startup/10-desktop-sidecar.py

USER root
COPY --chown=${NB_USER}:${NB_GID} binder/entrypoint.sh /entrypoint.sh
RUN chmod 0755 /entrypoint.sh /home/${NB_USER}/work/launcher.py \
    && chown -R ${NB_UID}:${NB_GID} /home/${NB_USER}

USER ${NB_USER}
WORKDIR /home/${NB_USER}/work
ENTRYPOINT ["/entrypoint.sh"]
CMD ["start-notebook.sh"]
