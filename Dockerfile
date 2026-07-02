# syntax=docker/dockerfile:1.7
# parameters
ARG REPO_NAME="Vins"
ARG DESCRIPTION="SLAM libray for Duckietown"
ARG MAINTAINER="Nils Klute (nils.klute@outlook.de)"
# pick an icon from: https://fontawesome.com/v4.7.0/icons/
ARG ICON="cube"

# ==================================================>
# ==> Do not change the code below this line
ARG ARCH
ARG DISTRO=daffy
ARG DOCKER_REGISTRY=docker.io
ARG BASE_IMAGE=dt-ros-commons
ARG BASE_TAG=${DISTRO}-${ARCH}
ARG LAUNCHER=default

# build Ceres Solver in its own stage so source-code edits (which change
# ./packages below) never invalidate this cache; only bumping the version
# here or changing the base image will trigger a rebuild
FROM ${DOCKER_REGISTRY}/duckietown/${BASE_IMAGE}:${BASE_TAG} as ceres-builder
RUN apt-get update && apt-get install -y --no-install-recommends \
    git \
    cmake \
    build-essential \
    libgoogle-glog-dev \
    libatlas-base-dev \
    && rm -rf /var/lib/apt/lists/*
RUN git clone --depth 1 --branch 1.14.0 https://github.com/ceres-solver/ceres-solver.git /tmp/ceres-solver && \
    cd /tmp/ceres-solver && \
    mkdir build && cd build && \
    cmake -DBUILD_TESTING=OFF -DBUILD_EXAMPLES=OFF .. && \
    make -j$(nproc) && make install

# define base image
FROM ${DOCKER_REGISTRY}/duckietown/${BASE_IMAGE}:${BASE_TAG} as base

# recall all arguments
ARG DISTRO
ARG REPO_NAME
ARG DESCRIPTION
ARG MAINTAINER
ARG ICON
ARG BASE_TAG
ARG BASE_IMAGE
ARG LAUNCHER
# - buildkit
ARG TARGETPLATFORM
ARG TARGETOS
ARG TARGETARCH
ARG TARGETVARIANT

# check build arguments
RUN dt-build-env-check "${REPO_NAME}" "${MAINTAINER}" "${DESCRIPTION}"

# define/create repository path
ARG REPO_PATH="${CATKIN_WS_DIR}/src/${REPO_NAME}"
ARG LAUNCH_PATH="${LAUNCH_DIR}/${REPO_NAME}"
RUN mkdir -p "${REPO_PATH}" "${LAUNCH_PATH}"
WORKDIR "${REPO_PATH}"

# keep some arguments as environment variables
ENV DT_MODULE_TYPE="${REPO_NAME}" \
    DT_MODULE_DESCRIPTION="${DESCRIPTION}" \
    DT_MODULE_ICON="${ICON}" \
    DT_MAINTAINER="${MAINTAINER}" \
    DT_REPO_PATH="${REPO_PATH}" \
    DT_LAUNCH_PATH="${LAUNCH_PATH}" \
    DT_LAUNCHER="${LAUNCHER}"

# install apt dependencies
COPY ./dependencies-apt.txt "${REPO_PATH}/"
RUN dt-apt-install ${REPO_PATH}/dependencies-apt.txt

# install python3 dependencies
ARG PIP_INDEX_URL="https://pypi.org/simple"
ENV PIP_INDEX_URL=${PIP_INDEX_URL}
COPY ./dependencies-py3.* "${REPO_PATH}/"
RUN dt-pip3-install "${REPO_PATH}/dependencies-py3.*"

# Ceres Solver, ROS deps (cv-bridge/image-transport/tf), glog, atlas, cmake and
# build-essential are already installed above via dependencies-apt.txt/dt-apt-install
# and via the ceres-builder stage above - no need to reinstall them here.
COPY --from=ceres-builder /usr/local /usr/local

# copy the source code
COPY ./packages "${REPO_PATH}/packages"

# copy the support files
RUN mkdir "./support_files"
COPY ./support_files "./support_files"

# build packages
# ccache is persisted via a BuildKit cache mount (not baked into the image layer)
# so repeated builds after source edits reuse compiled objects for unchanged
# translation units, even though catkin's own build/devel dirs are rebuilt fresh
# every time (required since this workspace uses a "linked" devel layout - the
# devel/ symlinks must point at real files inside the image, not a cache mount).
ENV CCACHE_DIR=/ccache
RUN --mount=type=cache,target=/ccache \
    . /opt/ros/${ROS_DISTRO}/setup.sh && \
  catkin build \
    --workspace ${CATKIN_WS_DIR}/ \
    --cmake-args \
      -DCMAKE_C_COMPILER_LAUNCHER=ccache \
      -DCMAKE_CXX_COMPILER_LAUNCHER=ccache

# install launcher scripts
COPY ./launchers/. "${LAUNCH_PATH}/"
RUN dt-install-launchers "${LAUNCH_PATH}"

RUN mkdir -p "/home/duckie/output/pose_graph"

# define default command
CMD ["bash", "-c", "dt-launcher-${DT_LAUNCHER}"]

# store module metadata
LABEL org.duckietown.label.module.type="${REPO_NAME}" \
    org.duckietown.label.module.description="${DESCRIPTION}" \
    org.duckietown.label.module.icon="${ICON}" \
    org.duckietown.label.platform.os="${TARGETOS}" \
    org.duckietown.label.platform.architecture="${TARGETARCH}" \
    org.duckietown.label.platform.variant="${TARGETVARIANT}" \
    org.duckietown.label.code.location="${REPO_PATH}" \
    org.duckietown.label.code.version.distro="${DISTRO}" \
    org.duckietown.label.base.image="${BASE_IMAGE}" \
    org.duckietown.label.base.tag="${BASE_TAG}" \
    org.duckietown.label.maintainer="${MAINTAINER}"
# <== Do not change the code above this line
# <==================================================
