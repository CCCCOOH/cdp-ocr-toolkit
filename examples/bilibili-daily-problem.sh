#!/usr/bin/env bash
# Example: Capture a Bilibili math problem and OCR it
#
# Usage: ./bilibili-daily-problem.sh <keyword>
#   ./bilibili-daily-problem.sh "200题"

set -euo pipefail

KEYWORD="${1:-200題}"

echo "==> Finding Chrome pages..."
PAGES=$(curl -s http://localhost:9222/json)

# Find the page matching the keyword
WS_URL=$(echo "$PAGES" | node -e "
const d=require('fs').readFileSync('/dev/stdin','utf8');
const pages=JSON.parse(d);
const match=pages.find(t=>t.title.includes('$KEYWORD'));
if(match) console.log(match.webSocketDebuggerUrl);
")

if [ -z "$WS_URL" ]; then
  echo "Error: No page matching '$KEYWORD' found."
  echo "Available pages:"
  echo "$PAGES" | node -e "
    const d=require('fs').readFileSync('/dev/stdin','utf8');
    JSON.parse(d).forEach(t=>console.log('  '+t.title));
  "
  exit 1
fi

echo "==> Found page, taking screenshot..."
node "$(dirname "$0")/../scripts/cdp_screenshot.js" "$WS_URL" /tmp/problem_screenshot.png

echo "==> OCR with macOS Vision..."
swift "$(dirname "$0")/../scripts/ocr_macos.swift" /tmp/problem_screenshot.png

echo ""
echo "==> Screenshot saved at: /tmp/problem_screenshot.png"
