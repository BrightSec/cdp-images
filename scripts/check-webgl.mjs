#!/usr/bin/env node
// Checks that the browser behind a CDP endpoint has WebGL and WebGL2.
// Chrome stopped falling back to SwiftShader on its own (159), and the image has no GPU,
// so a missing --enable-unsafe-swiftshader silently breaks pages that need WebGL.
//
// Usage: node scripts/check-webgl.mjs [http://127.0.0.1:9222]
// Needs Node 22+ (global WebSocket and fetch), no dependencies.

const base = process.argv[2] ?? 'http://127.0.0.1:9222';

async function waitForBrowser(timeoutMs) {
  const deadline = Date.now() + timeoutMs;
  for (;;) {
    try {
      const res = await fetch(`${base}/json/version`);
      if (res.ok) return await res.json();
    } catch {
      // not up yet
    }
    if (Date.now() > deadline) throw new Error(`No browser at ${base}`);
    await new Promise((r) => setTimeout(r, 500));
  }
}

const version = await waitForBrowser(30_000);
console.log(`Browser: ${version.Browser}`);

const ws = new WebSocket(version.webSocketDebuggerUrl);
await new Promise((resolve, reject) => {
  ws.onopen = resolve;
  ws.onerror = () => reject(new Error('Cannot open the CDP websocket'));
});

let lastId = 0;
const pending = new Map();
ws.onmessage = (event) => {
  const msg = JSON.parse(event.data);
  if (msg.id && pending.has(msg.id)) {
    pending.get(msg.id)(msg);
    pending.delete(msg.id);
  }
};

function send(method, params = {}, sessionId) {
  const msg = { id: ++lastId, method, params, ...(sessionId ? { sessionId } : {}) };
  ws.send(JSON.stringify(msg));
  return new Promise((resolve, reject) => {
    pending.set(msg.id, (reply) => (reply.error ? reject(new Error(`${method}: ${reply.error.message}`)) : resolve(reply.result)));
  });
}

const { targetId } = await send('Target.createTarget', { url: 'about:blank' });
const { sessionId } = await send('Target.attachToTarget', { targetId, flatten: true });
const { result } = await send(
  'Runtime.evaluate',
  {
    expression: `JSON.stringify({
      webgl: !!document.createElement('canvas').getContext('webgl'),
      webgl2: !!document.createElement('canvas').getContext('webgl2')
    })`,
    returnByValue: true
  },
  sessionId
);
await send('Target.closeTarget', { targetId });
ws.close();

const support = JSON.parse(result.value);
console.log(`WebGL: ${support.webgl}, WebGL2: ${support.webgl2}`);
if (!support.webgl || !support.webgl2) {
  console.error('WebGL is not available. Check --enable-unsafe-swiftshader in chromium/entrypoint.sh.');
  process.exit(1);
}
