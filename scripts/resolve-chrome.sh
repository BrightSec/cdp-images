#!/usr/bin/env bash
# Resolve a Chrome for Testing chrome-headless-shell build for linux64 and linux-arm64.
#
# Usage: scripts/resolve-chrome.sh [version]
#
# Without an argument the version of the Stable channel is used. The script fails if the
# feed has no linux64 or no linux-arm64 build of chrome-headless-shell for it.
#
# Prints KEY=VALUE lines (usable as $GITHUB_OUTPUT):
#   version=<x.y.z.w>
#   sha256_amd64=<sha256 of the linux64 zip>
#   sha256_arm64=<sha256 of the linux-arm64 zip>
set -euo pipefail

FEED_URL="https://googlechromelabs.github.io/chrome-for-testing/last-known-good-versions-with-downloads.json"
BASE_URL="https://storage.googleapis.com/chrome-for-testing-public"

VERSION="${1:-}"

if [ -z "${VERSION}" ]; then
  FEED=$(curl -fsSL "${FEED_URL}")
  VERSION=$(jq -er '.channels.Stable.version' <<<"${FEED}")
  if ! jq -e '[.channels.Stable.downloads["chrome-headless-shell"][].platform]
              | index("linux64") != null and index("linux-arm64") != null' <<<"${FEED}" >/dev/null; then
    echo "Stable ${VERSION} has no chrome-headless-shell for both linux64 and linux-arm64" >&2
    exit 1
  fi
fi

if ! [[ "${VERSION}" =~ ^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  echo "Unexpected version format: '${VERSION}'" >&2
  exit 1
fi

checksum() {
  curl -fsSL "${BASE_URL}/${VERSION}/$1/chrome-headless-shell-$1.zip" | sha256sum | cut -d' ' -f1
}

SHA_AMD64=$(checksum linux64)
SHA_ARM64=$(checksum linux-arm64)

for sha in "${SHA_AMD64}" "${SHA_ARM64}"; do
  if ! [[ "${sha}" =~ ^[a-f0-9]{64}$ ]]; then
    echo "Unexpected checksum: '${sha}'" >&2
    exit 1
  fi
done

echo "version=${VERSION}"
echo "sha256_amd64=${SHA_AMD64}"
echo "sha256_arm64=${SHA_ARM64}"
