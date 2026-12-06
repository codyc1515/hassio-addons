FROM ubuntu:22.04

ARG RUNNER_VERSION="latest"
ARG PYTHON_RELEASE_TAGS="3.12.13-22652080177"
ARG PLAYWRIGHT_PY_VERSION="1.58.0"
ARG REQUESTS_VERSION="2.33.1"
ARG RUN_INSTALLDEPS="false"
ARG TARGETARCH
ARG DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get install -y --no-install-recommends \
    curl \
    jq \
    ca-certificates \
    git \
    lsb-release \
    sudo \
    unzip \
    docker.io \
    python3 \
    python3-pip \
    python3-venv \
    python-is-python3 \
    libglib2.0-0 \
    libnspr4 \
    libnss3 \
    libatk1.0-0 \
    libatk-bridge2.0-0 \
    libdbus-1-3 \
    libcups2 \
    libxcb1 \
    libxkbcommon0 \
    libatspi2.0-0 \
    libx11-6 \
    libxcomposite1 \
    libxdamage1 \
    libxext6 \
    libxfixes3 \
    libxrandr2 \
    libgbm1 \
    libcairo2 \
    libpango-1.0-0 \
    libasound2 \
    libicu70 \
    liblttng-ust1 \
    && rm -rf /var/lib/apt/lists/*

RUN useradd -m -d /home/runner runner \
    && usermod -aG sudo,docker runner \
    && mkdir -p /etc/sudoers.d

WORKDIR /home/runner

RUN mkdir -p /home/runner/actions-runner \
    && cd /home/runner/actions-runner \
    && ARCH="${TARGETARCH}" \
    && if [ "$ARCH" = "amd64" ]; then RUNNER_ARCH="x64"; \
       elif [ "$ARCH" = "arm64" ]; then RUNNER_ARCH="arm64"; \
       elif [ "$ARCH" = "arm/v7" ] || [ "$ARCH" = "arm" ]; then RUNNER_ARCH="arm"; \
       else echo "Unsupported arch: $ARCH" && exit 1; fi \
    && if [ "$RUNNER_VERSION" = "latest" ]; then \
         RUNNER_VERSION="$(curl -fsSL --retry 3 https://api.github.com/repos/actions/runner/releases/latest | jq -er '.tag_name | select(test("^v[0-9]+\\.[0-9]+\\.[0-9]+$")) | ltrimstr("v")')"; \
       fi \
    && echo "Downloading GitHub Actions runner version $RUNNER_VERSION for $RUNNER_ARCH" \
    && curl -fsSL --retry 3 -o actions-runner.tar.gz \
       "https://github.com/actions/runner/releases/download/v${RUNNER_VERSION}/actions-runner-linux-${RUNNER_ARCH}-${RUNNER_VERSION}.tar.gz" \
    && tar -xzf actions-runner.tar.gz \
    && rm actions-runner.tar.gz \
    && printf "%s\\n" "${RUNNER_VERSION}" > .image-runner-version

ENV AGENT_TOOLSDIRECTORY=/opt/hostedtoolcache
ENV RUNNER_TOOL_CACHE=/opt/hostedtoolcache

RUN if [ "${RUN_INSTALLDEPS}" = "true" ]; then \
      /home/runner/actions-runner/bin/installdependencies.sh; \
    fi

# Pre-seed the Python toolcache so actions/setup-python can resolve common
# versions without downloading at job runtime.
# Use pinned release tags to keep builds deterministic and avoid GitHub API
# lookups and pip/network side effects in setup scripts.
# The python-versions archives are not relocatable: their binaries are built
# with an /opt/hostedtoolcache runpath, so install them there.
RUN set -eux; \
    case "${TARGETARCH}" in \
      amd64) PYTHON_ARCH="x64" ;; \
      arm64) PYTHON_ARCH="arm64" ;; \
      *) echo "Unsupported TARGETARCH for Python toolcache: ${TARGETARCH}" && exit 1 ;; \
    esac; \
    TOOLCACHE_ROOT="${AGENT_TOOLSDIRECTORY}"; \
    mkdir -p "${TOOLCACHE_ROOT}" /tmp/python-toolcache; \
    for PYTHON_RELEASE_TAG in ${PYTHON_RELEASE_TAGS}; do \
      PYTHON_VERSION="${PYTHON_RELEASE_TAG%%-*}"; \
      ASSET_URL="https://github.com/actions/python-versions/releases/download/${PYTHON_RELEASE_TAG}/python-${PYTHON_VERSION}-linux-22.04-${PYTHON_ARCH}.tar.gz"; \
      rm -rf /tmp/python-toolcache/*; \
      curl -fsSL "${ASSET_URL}" -o /tmp/python-toolcache/python.tgz; \
      tar -xzf /tmp/python-toolcache/python.tgz -C /tmp/python-toolcache; \
      (cd /tmp/python-toolcache && AGENT_TOOLSDIRECTORY="${TOOLCACHE_ROOT}" RUNNER_TOOL_CACHE="${TOOLCACHE_ROOT}" /bin/sh ./setup.sh); \
      DEST="${TOOLCACHE_ROOT}/Python/${PYTHON_VERSION}/${PYTHON_ARCH}"; \
      "${DEST}/python" -m pip install --no-cache-dir "playwright==${PLAYWRIGHT_PY_VERSION}"; \
      "${DEST}/python" -m pip install --no-cache-dir "requests==${REQUESTS_VERSION}"; \
      touch "${TOOLCACHE_ROOT}/Python/${PYTHON_VERSION}/${PYTHON_ARCH}.complete"; \
    done; \
    rm -rf /tmp/python-toolcache

COPY run.sh /run.sh
COPY maintenance.sh /usr/local/bin/runner-maintenance
RUN chmod +x /run.sh /usr/local/bin/runner-maintenance && chown -R runner:runner /home/runner /opt/hostedtoolcache

USER root
WORKDIR /home/runner/actions-runner

ENTRYPOINT ["/run.sh"]
