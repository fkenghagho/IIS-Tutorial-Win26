FROM quay.io/jupyter/minimal-notebook:ubuntu-24.04

ENV DEBIAN_FRONTEND=noninteractive
ENV ROS_DISTRO=jazzy
ARG ROS_PKG=desktop
LABEL version="ROS-${ROS_DISTRO}-${ROS_PKG}"

ENV ROS_PATH=/opt/ros/${ROS_DISTRO}
ENV ROS_ROOT=${ROS_PATH}/share/ros
ENV LANG=en_US.UTF-8
ENV LC_ALL=en_US.UTF-8
ENV PATH=/opt/TurboVNC/bin:/opt/cram-venv/bin:/home/jovyan/.local/bin:${PATH}
ENV DISPLAY=:1
ENV MUJOCO_GL=osmesa
ENV PIP_NO_CACHE_DIR=1
ENV UV_NO_CACHE=1

# --- Install base tools, locale, Graphviz, and MuJoCo/X11/Qt system libs --- #
USER root
RUN apt-get update && apt-get install -y --no-install-recommends \
        software-properties-common \
        gnupg2 \
        curl \
        wget \
        vim \
        git \
        byobu \
        net-tools \
        ca-certificates \
        build-essential \
        lsb-release \
        locales \
        graphviz \
        libgraphviz-dev \
        libosmesa6-dev \
        libgl1 \
        libxcb-cursor0 \
    && locale-gen en_US en_US.UTF-8 \
    && update-locale LC_ALL=en_US.UTF-8 LANG=en_US.UTF-8 \
    && rm -rf /var/lib/apt/lists/*

# --- Install ROS 2 Jazzy --- #
RUN add-apt-repository -y universe \
    && curl -sSL https://raw.githubusercontent.com/ros/rosdistro/master/ros.key -o /usr/share/keyrings/ros-archive-keyring.gpg \
    && echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/ros-archive-keyring.gpg] http://packages.ros.org/ros2/ubuntu $(. /etc/os-release && echo $UBUNTU_CODENAME) main" > /etc/apt/sources.list.d/ros2.list \
    && apt-get update && apt-get install -y --no-install-recommends \
        ros-dev-tools \
        ros-${ROS_DISTRO}-${ROS_PKG} \
        ros-${ROS_DISTRO}-cartographer \
        ros-${ROS_DISTRO}-dynamixel-sdk \
        ros-${ROS_DISTRO}-slam-toolbox \
        ros-${ROS_DISTRO}-urdf-launch \
        ros-${ROS_DISTRO}-urdf-tutorial \
        ros-${ROS_DISTRO}-turtle-tf2-py \
        ros-${ROS_DISTRO}-tf2-tools \
        ros-${ROS_DISTRO}-tf-transformations \
    && echo "source ${ROS_PATH}/setup.bash" >> /root/.bashrc \
    && echo "source ${ROS_PATH}/setup.bash" >> /home/${NB_USER}/.bashrc \
    && rm -rf /var/lib/apt/lists/*

RUN rosdep init && rosdep update && rosdep fix-permissions

# --- Install XFCE desktop and TurboVNC --- #
RUN apt-get update && apt-get install -y --no-install-recommends \
        dbus-x11 \
        firefox \
        tmux \
        xfce4 \
        xfce4-panel \
        xfce4-session \
        xfce4-settings \
        xorg \
        gnome-terminal \
        xubuntu-icon-theme \
        fonts-dejavu \
    && apt-get remove -y --purge xfce4-screensaver || true \
    && wget -q -O- https://packagecloud.io/dcommander/turbovnc/gpgkey | gpg --dearmor > /etc/apt/trusted.gpg.d/TurboVNC.gpg \
    && wget -O /etc/apt/sources.list.d/TurboVNC.list https://raw.githubusercontent.com/TurboVNC/repo/main/TurboVNC.list \
    && apt-get update && apt-get install -y --no-install-recommends turbovnc \
    && mkdir -p /opt/install /opt/cram-venv /home/${NB_USER}/src /home/${NB_USER}/work /home/${NB_USER}/.cache /home/${NB_USER}/.vnc \
    && chown -R ${NB_UID}:${NB_GID} /opt/install /opt/cram-venv /home/${NB_USER} \
    && rm -rf /var/lib/apt/lists/*

# --- Install websockify and Jupyter desktop/notebook helpers in base conda env --- #
USER ${NB_USER}
RUN mamba install -y websockify && mamba clean -afy

RUN pip install --no-cache-dir \
        ipywidgets \
        jupyter-resource-usage \
        jupyter-server-proxy \
        jupyterlab-git \
        jupyter-remote-desktop-proxy \
        jupyter_offlinenotebook \
        Pillow \
        rosdep \
        sidecar \
        lark \
        colcon-common-extensions \
        uv \
    && pip install --no-cache-dir https://raw.githubusercontent.com/yxzhan/extension-examples/main/cell-toolbar/dist/jupyterlab_examples_cell_toolbar-0.1.4.tar.gz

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

# --- Configure XFCE xstartup for TurboVNC --- #
RUN printf '#!/bin/sh\nunset SESSION_MANAGER\nunset DBUS_SESSION_BUS_ADDRESS\nexec dbus-run-session -- startxfce4\n' > /home/${NB_USER}/.vnc/xstartup \
    && chmod +x /home/${NB_USER}/.vnc/xstartup

# --- Copy course notebooks and entrypoint --- #
WORKDIR /home/${NB_USER}/work
COPY --chown=${NB_USER}:${NB_GID} ./ /home/${NB_USER}/work/

USER root
COPY --chown=${NB_USER}:${NB_GID} binder/entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh \
    && chown -R ${NB_UID}:${NB_GID} /home/${NB_USER}

USER ${NB_USER}
ENTRYPOINT ["/entrypoint.sh"]
CMD ["start-notebook.sh"]
