# CDP Images

Docker image for headless Chrome, published to [Docker Hub](https://hub.docker.com/r/brightsec/nextools-chrome) and AWS ECR.

## Image

`brightsec/nextools-chrome` - Multi-arch (amd64 + arm64) headless Chrome (`chrome-headless-shell`) for CDP automation.

- Base: `debian:bookworm-slim` (system libraries only, the browser does not come from Debian)
- Browser: `chrome-headless-shell` from [Chrome for Testing](https://googlechromelabs.github.io/chrome-for-testing/), pinned by exact version and verified by sha256 (`CHROME_VERSION`, `CHROME_SHA256_*` in `chromium/Dockerfile`)
- Mode: always headless (headless shell binary, no `--headless` flag)
- Port: 9222 (CDP)

## Updating Chrome

The `Auto version bump` workflow runs every Saturday (or by hand) and opens a PR when the Stable channel of Chrome for Testing is newer than the pin. It uses `scripts/resolve-chrome.sh`, which also prints the checksums:

```bash
scripts/resolve-chrome.sh            # Stable
scripts/resolve-chrome.sh 158.0.8127.107
```

Merging the PR builds and pushes the image. Clusters and CI pin the image by digest, so a new build does not reach them until the digest is updated there.

## Usage

```bash
docker run -d -p 9222:9222 brightsec/nextools-chrome
curl http://localhost:9222/json/version
```

## Build locally

```bash
cd chromium
make build-local
make test
```
