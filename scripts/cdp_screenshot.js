#!/usr/bin/env node
/**
 * cdp_screenshot.js — Capture browser page screenshot via Chrome DevTools Protocol
 *
 * Usage: node cdp_screenshot.js <page_ws_url> [output_path]
 *
 * Example:
 *   node cdp_screenshot.js "ws://localhost:9222/devtools/page/ABC123" /tmp/shot.png
 *
 * To list available pages:
 *   curl -s http://localhost:9222/json | node -e "
 *   const d=require('fs').readFileSync('/dev/stdin','utf8');
 *   JSON.parse(d).forEach(t=>console.log(t.webSocketDebuggerUrl,'|',t.title))
 *   "
 */

const { WebSocket } = require('ws');
const fs = require('fs');

const wsUrl = process.argv[2];
const outputPath = process.argv[3] || '/tmp/cdp_screenshot.png';

if (!wsUrl) {
  console.error('Usage: node cdp_screenshot.js <page_ws_url> [output_path]');
  console.error('');
  console.error('To list available pages:');
  console.error('  curl -s http://localhost:9222/json | node -e "');
  console.error('    const d=require(\"fs\").readFileSync(\"/dev/stdin\",\"utf8\");');
  console.error('    JSON.parse(d).forEach(t=>console.log(t.webSocketDebuggerUrl,\"|\",t.title))');
  console.error('  "');
  process.exit(1);
}

const ws = new WebSocket(wsUrl);
let msgId = 1;

function send(method, params) {
  const id = msgId++;
  ws.send(JSON.stringify({ id, method, params: params || {} }));
  return new Promise((resolve) => {
    const handler = (data) => {
      try {
        const resp = JSON.parse(data.toString());
        if (resp.id === id) {
          ws.removeListener('message', handler);
          resolve(resp);
        }
      } catch (e) {
        // Skip non-JSON messages
      }
    };
    ws.on('message', handler);
  });
}

ws.on('open', async () => {
  try {
    await send('Page.enable');
    const result = await send('Page.captureScreenshot', {
      format: 'png',
      fromSurface: true
    });
    if (!result.result || !result.result.data) {
      console.error('Error: No screenshot data returned');
      process.exit(1);
    }
    const buf = Buffer.from(result.result.data, 'base64');
    fs.writeFileSync(outputPath, buf);
    console.log('Screenshot saved: ' + outputPath + ' (' + (buf.length / 1024).toFixed(1) + ' KB)');
  } catch (e) {
    console.error('Error:', e.message);
    process.exit(1);
  }
  ws.close();
});

ws.on('error', (err) => {
  console.error('WebSocket error:', err.message);
  process.exit(1);
});
