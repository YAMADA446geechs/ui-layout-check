#!/bin/bash
set -e

URL="$1"
STORAGE_STATE="$2"
OUT_PNG="${3:-out/web.png}"
FULL_PAGE="${FULL_PAGE:-}"
WAIT_MS="${WAIT_MS:-}"
VIEWPORT_WIDTH="${VIEWPORT_WIDTH:-}"
VIEWPORT_HEIGHT="${VIEWPORT_HEIGHT:-}"

out_dir="$(dirname "$OUT_PNG")"
mkdir -p "$out_dir"

# region agent log
ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
LOG_DIR="$ROOT_DIR/.cursor"
LOG_PATH="$LOG_DIR/debug.log"
mkdir -p "$LOG_DIR"
json_escape() { printf '%s' "$1" | sed 's/\\/\\\\/g; s/"/\\"/g'; }
log_ndjson() {
  local hypothesis_id="$1"
  local location="$2"
  local message="$3"
  local data="$4"
  printf '{"sessionId":"debug-session","runId":"pre-fix","hypothesisId":"%s","location":"%s","message":"%s","data":%s,"timestamp":%s}\n' \
    "$hypothesis_id" "$location" "$message" "$data" "$(date +%s%3N)" >> "$LOG_PATH"
}
# endregion

# region agent log
log_ndjson "H6" "scripts/screenshot.sh:20" "screenshot_start" \
  "{\"url\":\"$(json_escape "$URL")\",\"storageState\":\"$(json_escape "$STORAGE_STATE")\",\"outPng\":\"$(json_escape "$OUT_PNG")\"}"
# endregion

node_path="$(command -v node 2>/dev/null || true)"
node_exe_path="$(command -v node.exe 2>/dev/null || true)"
npx_path="$(command -v npx 2>/dev/null || true)"
node_version="$(node -v 2>/dev/null || true)"
npx_version="$(npx -v 2>/dev/null || true)"
# region agent log
log_ndjson "H6" "scripts/screenshot.sh:27" "runtime_env" \
  "{\"nodePath\":\"$(json_escape "$node_path")\",\"nodeExePath\":\"$(json_escape "$node_exe_path")\",\"npxPath\":\"$(json_escape "$npx_path")\",\"nodeVersion\":\"$(json_escape "$node_version")\",\"npxVersion\":\"$(json_escape "$npx_version")\"}"
# endregion

if [[ -n "$STORAGE_STATE" ]]; then
  # region agent log
  log_ndjson "H6" "scripts/screenshot.sh:26" "screenshot_with_storage" \
    "{\"storageState\":\"$(json_escape "$STORAGE_STATE")\"}"
  # endregion
fi

node_cmd=""
if [[ -n "$node_path" ]]; then
  node_cmd="$node_path"
elif [[ -n "$node_exe_path" ]]; then
  node_cmd="$node_exe_path"
fi
# region agent log
log_ndjson "H6" "scripts/screenshot.sh:40" "node_cmd_selected" \
  "{\"nodeCmd\":\"$(json_escape "$node_cmd")\"}"
# endregion
if [[ -z "$node_cmd" ]]; then
  # region agent log
  log_ndjson "H6" "scripts/screenshot.sh:44" "node_missing" \
    "{\"message\":\"WSL node not found\"}"
  # endregion
  echo "WSL に node が見つかりません。WSL で node をインストールしてください (例: sudo apt-get install nodejs npm)。"
  exit 1
fi
if [[ -z "$npx_path" ]]; then
  echo "WSL に npx が見つかりません。WSL で npm をインストールしてください (例: sudo apt-get install npm)。"
  exit 1
fi

storage_state_abs=""
if [[ -n "$STORAGE_STATE" ]]; then
  storage_state_abs="$(realpath "$STORAGE_STATE" 2>/dev/null || true)"
  if [[ -z "$storage_state_abs" ]]; then
    # region agent log
    log_ndjson "H6" "scripts/screenshot.sh:51" "storage_state_missing" \
      "{\"storageState\":\"$(json_escape "$STORAGE_STATE")\"}"
    # endregion
    echo "storage-state が見つかりません: $STORAGE_STATE"
    exit 1
  fi
fi

tmp_script="$LOG_DIR/playwright_screenshot.js"
out_png_abs="$(realpath "$OUT_PNG" 2>/dev/null || true)"
if [[ -z "$out_png_abs" ]]; then
  out_png_abs="$OUT_PNG"
fi
# region agent log
log_ndjson "H6" "scripts/screenshot.sh:63" "path_mapping" \
  "{\"tmpScript\":\"$(json_escape "$tmp_script")\",\"storageState\":\"$(json_escape "$storage_state_abs")\",\"outPng\":\"$(json_escape "$out_png_abs")\"}"
# endregion

cat > "$tmp_script" <<'EOF'
const { chromium } = require('playwright');
(async()=> {
  const browser = await chromium.launch();
  const viewportWidth = parseInt(process.env.VIEWPORT_WIDTH || '', 10);
  const viewportHeight = parseInt(process.env.VIEWPORT_HEIGHT || '', 10);
  const fullPage = (process.env.FULL_PAGE || '').toLowerCase() === 'true';
  const waitMs = parseInt(process.env.WAIT_MS || '', 10);
  const contextOptions = {};
  if (process.env.STORAGE_STATE) {
    contextOptions.storageState = process.env.STORAGE_STATE;
  }
  if (!Number.isNaN(viewportWidth) && !Number.isNaN(viewportHeight)) {
    contextOptions.viewport = { width: viewportWidth, height: viewportHeight };
  }
  const context = await browser.newContext(contextOptions);
  const page = await context.newPage();
  await page.goto(process.env.URL, { waitUntil: 'networkidle' });
  if (!Number.isNaN(waitMs)) {
    await page.waitForTimeout(waitMs);
  }
  await page.screenshot({
    path: process.env.OUT_PNG || 'out/web.png',
    fullPage,
  });
  await browser.close();
})().catch(e => { console.error(e); process.exit(1); });
EOF

  # region agent log
  log_ndjson "H6" "scripts/screenshot.sh:78" "npx_run_start" \
    "{\"nodeCmd\":\"$(json_escape "$node_cmd")\"}"
  # endregion
  npx_log="$(mktemp)"
  set +e
  (
    cd "$ROOT_DIR" || exit 1
    STORAGE_STATE="$storage_state_abs" URL="$URL" OUT_PNG="$out_png_abs" \
    FULL_PAGE="$FULL_PAGE" WAIT_MS="$WAIT_MS" \
    VIEWPORT_WIDTH="$VIEWPORT_WIDTH" VIEWPORT_HEIGHT="$VIEWPORT_HEIGHT" \
      "$node_cmd" "$tmp_script"
  ) >"$npx_log" 2>&1
  npx_exit="$?"
  set -e
  npx_tail="$(tail -n 20 "$npx_log" 2>/dev/null | tr '\n' ' ' | sed 's/"/\\"/g')"
  # region agent log
  log_ndjson "H6" "scripts/screenshot.sh:90" "npx_run_output" \
    "{\"tail\":\"$npx_tail\"}"
  # endregion
  # region agent log
  log_ndjson "H6" "scripts/screenshot.sh:84" "npx_run_result" \
    "{\"exitCode\":\"$npx_exit\"}"
  # endregion
  if [[ "$npx_exit" -ne 0 ]] && grep -q "Please run the following command to download new browsers" "$npx_log"; then
    # region agent log
    log_ndjson "H6" "scripts/screenshot.sh:96" "browser_install_needed" \
      "{\"message\":\"running npx playwright install\"}"
    # endregion
    set +e
    (cd "$ROOT_DIR" && "$npx_path" playwright install) >"$npx_log" 2>&1
    install_exit="$?"
    set -e
    install_tail="$(tail -n 20 "$npx_log" 2>/dev/null | tr '\n' ' ' | sed 's/"/\\"/g')"
    # region agent log
    log_ndjson "H6" "scripts/screenshot.sh:104" "browser_install_result" \
      "{\"exitCode\":\"$install_exit\",\"tail\":\"$install_tail\"}"
    # endregion
    if [[ "$install_exit" -eq 0 ]]; then
      set +e
      (
        cd "$ROOT_DIR" || exit 1
        STORAGE_STATE="$storage_state_abs" URL="$URL" OUT_PNG="$out_png_abs" \
        FULL_PAGE="$FULL_PAGE" WAIT_MS="$WAIT_MS" \
        VIEWPORT_WIDTH="$VIEWPORT_WIDTH" VIEWPORT_HEIGHT="$VIEWPORT_HEIGHT" \
          "$node_cmd" "$tmp_script"
      ) >"$npx_log" 2>&1
      npx_exit="$?"
      set -e
      retry_tail="$(tail -n 20 "$npx_log" 2>/dev/null | tr '\n' ' ' | sed 's/"/\\"/g')"
      # region agent log
      log_ndjson "H6" "scripts/screenshot.sh:115" "npx_run_retry_result" \
        "{\"exitCode\":\"$npx_exit\",\"tail\":\"$retry_tail\"}"
      # endregion
    fi
  fi
  if [[ "$npx_exit" -ne 0 ]]; then
    # region agent log
    log_ndjson "H6" "scripts/screenshot.sh:88" "playwright_missing" \
      "{\"message\":\"playwright module not available or node failed\"}"
    # endregion
  echo "playwright の実行に失敗しました。npm install playwright と npx playwright install を試してください。"
  echo "詳細: $npx_tail"
    exit "$npx_exit"
  fi
if [[ -z "$STORAGE_STATE" ]]; then
  # region agent log
  log_ndjson "H6" "scripts/screenshot.sh:32" "screenshot_without_storage" \
    "{\"storageState\":\"\"}"
  # endregion
fi

exit_code="$?"
web_exists="false"
web_size=""
if [[ -f "$OUT_PNG" ]]; then
  web_exists="true"
  web_size="$(wc -c < "$OUT_PNG" | tr -d '[:space:]')"
fi
# region agent log
log_ndjson "H6" "scripts/screenshot.sh:45" "screenshot_done" \
  "{\"exitCode\":\"$exit_code\",\"webPngExists\":\"$web_exists\",\"webPngBytes\":\"$(json_escape "$web_size")\"}"
# endregion

exit "$exit_code"
