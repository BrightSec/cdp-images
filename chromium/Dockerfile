# Stage 1: download Chrome for Testing chrome-headless-shell and verify its checksum.
# The version and checksums are updated by .github/workflows/version-bump.yml
# (see scripts/resolve-chrome.sh).
FROM debian:bookworm-slim AS chrome

ARG DEBIAN_FRONTEND=noninteractive
ARG TARGETARCH
ARG CHROME_VERSION=158.0.8127.107
ARG CHROME_SHA256_AMD64=a471489f6d63a8bf235009d2a74f4465e9adff3c79eb8620602775a284b999af
ARG CHROME_SHA256_ARM64=efa5fb5763113b9ef27ca815ec53550e20626c033681a59a7f00bbbde7a59bcd

RUN apt-get update && \
    apt-get install -y --no-install-recommends ca-certificates curl unzip && \
    rm -rf /var/lib/apt/lists/*

RUN set -eu; \
    case "${TARGETARCH}" in \
      amd64) PLATFORM=linux64; SHA256="${CHROME_SHA256_AMD64}" ;; \
      arm64) PLATFORM=linux-arm64; SHA256="${CHROME_SHA256_ARM64}" ;; \
      *) echo "Unsupported TARGETARCH: ${TARGETARCH}" >&2; exit 1 ;; \
    esac; \
    curl -fsSL -o /tmp/chrome.zip \
      "https://storage.googleapis.com/chrome-for-testing-public/${CHROME_VERSION}/${PLATFORM}/chrome-headless-shell-${PLATFORM}.zip"; \
    echo "${SHA256}  /tmp/chrome.zip" | sha256sum -c -; \
    unzip -q /tmp/chrome.zip -d /opt; \
    mv "/opt/chrome-headless-shell-${PLATFORM}" /opt/chrome-headless-shell

# Stage 2: runtime image.
FROM debian:bookworm-slim

ARG DEBIAN_FRONTEND=noninteractive
ENV RD_PORT=9222

# Shared libraries of chrome-headless-shell (see deb.deps in the Chrome for Testing archive).
RUN apt-get update && \
    apt-get install -y --no-install-recommends \
        ca-certificates \
        dumb-init \
        socat \
        wget \
        fontconfig \
        fonts-liberation \
        procps \
        libasound2 \
        libatk-bridge2.0-0 \
        libatk1.0-0 \
        libatspi2.0-0 \
        libdbus-1-3 \
        libexpat1 \
        libgbm1 \
        libglib2.0-0 \
        libnspr4 \
        libnss3 \
        libx11-6 \
        libxcb1 \
        libxcomposite1 \
        libxdamage1 \
        libxext6 \
        libxfixes3 \
        libxkbcommon0 \
        libxrandr2 \
    && apt-get clean && rm -rf /var/lib/apt/lists/* /tmp/* /var/tmp/*

COPY --from=chrome /opt/chrome-headless-shell /opt/chrome-headless-shell

# Fail the build if a new Chrome version needs a library that is not installed above.
RUN if ldd /opt/chrome-headless-shell/chrome-headless-shell | grep "not found"; then \
      echo "chrome-headless-shell has unresolved shared libraries" >&2; exit 1; \
    fi

RUN groupadd -r chromium && useradd --create-home -rm -g chromium -G audio,video chromium

WORKDIR /home/chromium

COPY --chown=chromium:chromium entrypoint.sh /home/chromium/

USER chromium
ENTRYPOINT ["dumb-init", "--", "/bin/sh", "/home/chromium/entrypoint.sh"]
