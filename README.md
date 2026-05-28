# 📸 CDP OCR Toolkit

**Browser screenshot via Chrome DevTools Protocol + text extraction via macOS Vision framework.**

No third-party OCR services (no Google Vision, no OpenAI, no subscription fees). Pure Apple built-in.

> Works on macOS 10.15+ with any DevTools-enabled browser (Chrome, Edge, Brave, Chromium).

---

## What It Does

| Step | What | How |
|------|------|-----|
| 1️⃣ | Capture browser page | **CDP** (`Page.captureScreenshot`) — no fullscreen OS screenshot, just the page viewport |
| 2️⃣ | Extract text | **macOS Vision** (`VNRecognizeTextRequest`) — zh-Hans + en-US, accurate mode |
| 3️⃣ | Output | Plain text in reading order, ready for reuse |

**Typical use cases:**
- Grab math problems from 哔哩哔哩 / YouTube / courseware
- OCR slides in a browser tab
- Extract text from web pages behind anti-bot measures that block curl

---

## Quick Start

### 1. Prerequisites

```bash
# macOS 10.15+ (Ventura+ recommended)
# Node.js 18+ (for CDP WebSocket)
node --version

# Chrome/Chromium started with remote debugging
# Close all Chrome instances first, then:
/Applications/Google\ Chrome.app/Contents/MacOS/Google\ Chrome \
  --remote-debugging-port=9222 \
  --no-first-run \
  --new-window
```

> 💡 If Chrome is already running, use the `--user-data-dir` flag with a separate profile:
> ```bash
> /Applications/Google\ Chrome.app/Contents/MacOS/Google\ Chrome \
>   --remote-debugging-port=9222 \
>   --user-data-dir=/tmp/chrome-debug \
>   --no-first-run \
>   --new-window
> ```

### 2. Install

```bash
git clone https://github.com/CCCCOOH/cdp-ocr-toolkit.git
cd cdp-ocr-toolkit
npm install
```

### 3. Take a Screenshot

```bash
# List open Chrome pages to find your target
npm run list-pages

# Take a screenshot
npm run screenshot "ws://localhost:9222/devtools/page/ABC123" /tmp/shot.png
```

### 4. OCR the Screenshot

```bash
swift scripts/ocr_macos.swift /tmp/shot.png
```

**Example output:**
```
武忠祥教授考研数学超越120分-每日一题

         1
     x·e^{——}
         x-1
f(x)= ————————
      x(x-1)(x-2)

在下列哪个区间内无界（ ）

(A) (-∞, 0)
(B) (0, 1)
(C) (1, 2)
(D) (2, +∞)
```

---

## Full Example: B站每日一题

```bash
# Full workflow in one go
./examples/bilibili-daily-problem.sh "200题"
```

Or step by step:

```bash
# 1. Find the page WebSocket URL
WS=$(curl -s http://localhost:9222/json | node -e "
  process.stdin.on('data',d=>{
    const pages=JSON.parse(d.toString());
    const p=pages.find(t=>t.title.includes('200题'));
    if(p) console.log(p.webSocketDebuggerUrl);
  })
")

# 2. Optional: fullscreen the video player via a quick JS call in the browser
#    (open DevTools console and run:)
#    document.querySelector('.bpx-player-ctrl-full')?.click()
#
#    This makes the OCR capture only the problem content, not the page chrome.

# 3. Screenshot
node scripts/cdp_screenshot.js "$WS" /tmp/problem.png

# 4. OCR
swift scripts/ocr_macos.swift /tmp/problem.png
```

---

## Scripts Reference

### `scripts/cdp_screenshot.js`

```
Usage: node scripts/cdp_screenshot.js <page_ws_url> [output_path]

Arguments:
  page_ws_url   WebSocket URL of the target page (from /json endpoint)
  output_path   Output PNG path (default: /tmp/cdp_screenshot.png)
```

**How it works:**
1. Connects to the browser's DevTools endpoint via WebSocket
2. Calls `Page.captureScreenshot` with `format: 'png'`
3. Writes the base64-decoded result to disk

No Origin header is sent — modern Chrome versions accept connections without one.

### `scripts/ocr_macos.swift`

```
Usage: swift scripts/ocr_macos.swift <image_path>
```

**How it works:**
1. Loads the image via `NSImage` → `CGImage`
2. Creates a `VNRecognizeTextRequest` with:
   - Languages: `["zh-Hans", "en-US"]` (Chinese + English)
   - Level: `.accurate` (slower but better for mixed text + math symbols)
   - No language correction (preserves raw recognition)
3. Prints recognized lines in reading order (top-to-bottom)

---

## Behind the Scenes

### Why CDP instead of screencapture?

| Method | Quality | Speed | Requires Assistive Access? | Captures Only the Page? |
|--------|---------|-------|---------------------------|------------------------|
| `screencapture` (full screen) | ✅ Native res | ⚡ Fast | ❌ No | ❌ Captures desktop too |
| `screencapture -l` (window) | ✅ Native res | ⚡ Fast | ✅ Yes | ❌ Window chrome included |
| **CDP captureScreenshot** (this tool) | ✅ Viewport only | ⚡ Fastest | ❌ No | ✅ Just the page content |

### Why macOS Vision instead of Tesseract?

| Feature | macOS Vision | Tesseract |
|---------|-------------|-----------|
| Chinese (zh-Hans) | ✅ Excellent | ⚠️ Needs extra language pack |
| Mixed Chinese + English | ✅ Great | ⚠️ Often misaligns |
| Math symbols | ✅ Reasonable | ❌ Poor |
| Requires downloads | ❌ Built into macOS | ✅ Need `tesseract-ocr-chi-sim` |
| Speed | 🔥 Fast (GPU) | 🐢 CPU-only |

---

## Troubleshooting

### CDP returns 403 Forbidden

```bash
# Your Chrome might need an explicit allowed-origins flag
# Close Chrome and restart with:
open -a "Google Chrome" --args --remote-debugging-port=9222 --remote-allow-origins=*
```

### No pages returned from /json endpoint

```bash
# Check Chrome is running with debugging enabled
curl -s http://localhost:9222/json/version

# Expected output:
# {"Browser": "Chrome/...", "webSocketDebuggerUrl": "ws://..."}
```

### Port 9222 already in use

```bash
# Use a different port
# Open Chrome with:
open -a "Google Chrome" --args --remote-debugging-port=9223
# Then update all URLs: http://localhost:9223/json
```

### OCR returns garbage

- Make sure the video player is fullscreened (text is larger)
- Use `.accurate` recognition level (already set)
- Ensure good lighting/contrast in the source image
- For pure math (no natural language), try English-only: change `zh-Hans` to `en-US`

### No WebSocket module in Node

```bash
# From the project root:
npm install
```

---

## API Reference

### CDP Endpoints

| Endpoint | Returns | Purpose |
|----------|---------|---------|
| `GET http://localhost:9222/json/version` | Browser info + browser-level WS | Version check |
| `GET http://localhost:9222/json` | Array of page targets | List open tabs |
| `WS ws://localhost:9222/devtools/page/<id>` | Page-level session | Page interaction (screenshot, eval, etc.) |

### CDP Commands Used

| Command | Parameters | Purpose |
|---------|-----------|---------|
| `Page.enable` | `{}` | Enable page domain events |
| `Page.captureScreenshot` | `{format: "png", fromSurface: true}` | Capture viewport |

---

## License

MIT — Use freely, modify freely, share freely.

## Contributing

PRs welcome! If you add support for other platforms (Windows via Edge DevTools, Linux via Chromium), feel free to open a pull request.
