const fs = require('fs');
const path = require('path');
const { chromium } = require('playwright');

const args = process.argv.slice(2);
let url = '';
let outPath = '';
let browserName = 'chromium';
let userAgent = '';
let viewportWidth = '';
let viewportHeight = '';
let timeoutMs = '';

for (let i = 0; i < args.length; i += 1) {
  const arg = args[i];
  if (arg === '--url') {
    url = args[i + 1];
    i += 1;
  } else if (arg === '--out') {
    outPath = args[i + 1];
    i += 1;
  } else if (arg === '--browser') {
    browserName = args[i + 1];
    i += 1;
  } else if (arg === '--user-agent') {
    userAgent = args[i + 1];
    i += 1;
  } else if (arg === '--viewport-width') {
    viewportWidth = args[i + 1];
    i += 1;
  } else if (arg === '--viewport-height') {
    viewportHeight = args[i + 1];
    i += 1;
  } else if (arg === '--timeout-ms') {
    timeoutMs = args[i + 1];
    i += 1;
  }
}

if (!url || !outPath) {
  console.error('使い方: node ./scripts/create_storage_state.js --url <ログインURL> --out <保存先JSON> [--timeout-ms 60000]');
  process.exit(1);
}

const resolvedOutPath = path.resolve(outPath);
const outDir = path.dirname(resolvedOutPath);
fs.mkdirSync(outDir, { recursive: true });

(async () => {
  const launchOptions = { headless: false };
  const normalized = String(browserName || '').toLowerCase();
  if (normalized === 'chrome') {
    launchOptions.channel = 'chrome';
  } else if (normalized === 'msedge') {
    launchOptions.channel = 'msedge';
  } else if (normalized !== 'chromium') {
    console.error('対応していないブラウザ指定です。chromium / chrome / msedge が使えます。');
    process.exit(1);
  }

  const contextOptions = {};
  if (userAgent) {
    contextOptions.userAgent = userAgent;
  }
  const width = parseInt(viewportWidth, 10);
  const height = parseInt(viewportHeight, 10);
  if (!Number.isNaN(width) && !Number.isNaN(height)) {
    contextOptions.viewport = { width, height };
  }

  const browser = await chromium.launch(launchOptions);
  const context = await browser.newContext(contextOptions);
  const page = await context.newPage();

  const gotoTimeout = parseInt(timeoutMs, 10);
  const navigationOptions = { waitUntil: 'domcontentloaded' };
  if (!Number.isNaN(gotoTimeout) && gotoTimeout > 0) {
    navigationOptions.timeout = gotoTimeout;
  }
  await page.goto(url, navigationOptions);
  console.log('ログイン後に Enter を押してください。');

  await new Promise((resolve) => {
    process.stdin.resume();
    process.stdin.once('data', () => resolve());
  });

  await context.storageState({ path: resolvedOutPath });
  await browser.close();
  console.log(`保存しました: ${resolvedOutPath}`);
})().catch((err) => {
  console.error(err);
  process.exit(1);
});
