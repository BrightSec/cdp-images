#!/bin/sh

if [ -d /home/chromium/.fonts ] && [ "$(ls -A /home/chromium/.fonts/)" ]; then
  fc-cache -f -v
fi

RD_PORT="${RD_PORT:=9222}"
INTERNAL_PORT=$((RD_PORT + 1))

# chrome-headless-shell only binds to 127.0.0.1 regardless of
# --remote-debugging-address. Socat exposes CDP on all interfaces
# for bridge network, k8s pod-to-pod, and docker-compose services.
# Chrome 159 no longer falls back to SwiftShader for WebGL without an explicit opt-in.
# There is no GPU in the container, so without --enable-unsafe-swiftshader WebGL is gone
# and pages that need it (maps, canvas apps) render an error instead of their content.
# scripts/check-webgl.mjs checks it in the validate job.
socat tcp-listen:$RD_PORT,bind=0.0.0.0,reuseaddr,fork tcp:127.0.0.1:$INTERNAL_PORT &

(ulimit -n 65000 || true) && (ulimit -p 65000 || true) && exec /opt/chrome-headless-shell/chrome-headless-shell \
  --enable-automation \
  --enable-unsafe-swiftshader \
  --silent-debugger-extension-api \
  --allow-pre-commit-input \
  --disable-gpu \
  --disable-gpu-process-crash-limit \
  --disable-background-networking \
  --disable-background-timer-throttling \
  --disable-backgrounding-occluded-windows \
  --disable-renderer-backgrounding \
  --disable-breakpad \
  --disable-client-side-phishing-detection \
  --disable-setuid-sandbox \
  --disable-default-apps \
  --disable-speech-api \
  --disable-dev-shm-usage \
  --disable-domain-reliability \
  --disable-notifications \
  --disable-extensions \
  --disable-field-trial-config \
  --disable-popup-blocking \
  --disable-prompt-on-repost \
  --disable-search-engine-choice-screen \
  --disable-offer-store-unmasked-wallet-cards \
  --disable-sync \
  --disable-component-extensions-with-background-pages \
  --deny-permission-prompts \
  --disable-print-preview \
  --noerrdialogs \
  --disable-hang-monitor \
  --disable-ipc-flooding-protection \
  --disable-component-update \
  --export-tagged-pdf \
  --force-color-profile=srgb \
  --no-zygote \
  --start-maximized \
  --password-store=basic \
  --use-mock-keychain \
  --disable-features=Translate,AcceptCHFrame,MediaRouter,OptimizationHints,ProcessPerSiteUpToMainFrameThreshold,ImprovedCookieControls \
  --enable-features=NetworkServiceInProcess2 \
  --hide-scrollbars \
  --ignore-certificate-errors \
  --ignore-certificate-errors-spki-list \
  --ignore-ssl-errors \
  --ignore-unknown-auth-factors \
  --metrics-recording-only \
  --mute-audio \
  --no-first-run \
  --no-sandbox \
  --no-default-browser-check \
  --remote-debugging-address=127.0.0.1 \
  --remote-debugging-port="$INTERNAL_PORT" \
  --user-data-dir=/home/chromium/ \
  --window-size=1920,1080 \
  --window-position=0,0 \
  --log-level=2 \
  "$@"
