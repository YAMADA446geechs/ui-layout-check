#!/bin/bash
set -e

# region agent log
ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
LOG_DIR="$ROOT_DIR/.cursor"
export XDG_CACHE_HOME="${XDG_CACHE_HOME:-$ROOT_DIR/.cache}"
mkdir -p "$XDG_CACHE_HOME/fontconfig"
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
log_ndjson "H4" "scripts/run.sh:18" "run_start" \
  "{\"cwd\":\"$(json_escape "$(pwd)")\"}"
# endregion

while [[ $# -gt 0 ]]; do
  case $1 in
    --svg) SVG="$2"; shift 2 ;;
    --design-url) DESIGN_URL="$2"; shift 2 ;;
    --url) URL="$2"; shift 2 ;;
    --pr)  PR="$2"; shift 2 ;;
    --storage-state) STORAGE_STATE="$2"; shift 2 ;;
    --design-storage-state) DESIGN_STORAGE_STATE="$2"; shift 2 ;;
    --out-dir) OUT_DIR="$2"; shift 2 ;;
    --case-id) CASE_ID="$2"; shift 2 ;;
    --cases) CASES="$2"; shift 2 ;;
    --viewport-width) VIEWPORT_WIDTH="$2"; shift 2 ;;
    --viewport-height) VIEWPORT_HEIGHT="$2"; shift 2 ;;
    --full-page) FULL_PAGE="$2"; shift 2 ;;
    --wait-ms) WAIT_MS="$2"; shift 2 ;;
    --design-viewport-width) DESIGN_VIEWPORT_WIDTH="$2"; shift 2 ;;
    --design-viewport-height) DESIGN_VIEWPORT_HEIGHT="$2"; shift 2 ;;
    --design-full-page) DESIGN_FULL_PAGE="$2"; shift 2 ;;
    --design-wait-ms) DESIGN_WAIT_MS="$2"; shift 2 ;;
    *) shift ;;
  esac
done

if [[ -n "$CASES" ]]; then
  node ./scripts/run_cases.js --cases "$CASES"
  exit $?
fi

OUT_DIR="${OUT_DIR:-out}"
mkdir -p "$OUT_DIR"

# region agent log
log_ndjson "H4" "scripts/run.sh:30" "run_args" \
  "{\"svg\":\"$(json_escape "$SVG")\",\"designUrl\":\"$(json_escape "$DESIGN_URL")\",\"url\":\"$(json_escape "$URL")\",\"pr\":\"$(json_escape "$PR")\",\"storageState\":\"$(json_escape "$STORAGE_STATE")\",\"designStorageState\":\"$(json_escape "$DESIGN_STORAGE_STATE")\",\"outDir\":\"$(json_escape "$OUT_DIR")\",\"caseId\":\"$(json_escape "$CASE_ID")\"}"
# endregion

# region agent log
log_ndjson "H5" "scripts/run.sh:35" "run_steps" \
  "{\"steps\":\"design,screenshot,overlay,diff,report\"}"
# endregion

# region agent log
log_ndjson "H4" "scripts/run.sh:41" "step_svg_to_png_start" "{}"
# endregion
DESIGN_PNG="$OUT_DIR/design.png"
WEB_PNG="$OUT_DIR/web.png"

if [[ -n "$DESIGN_URL" ]]; then
  FULL_PAGE="$DESIGN_FULL_PAGE" WAIT_MS="$DESIGN_WAIT_MS" \
  VIEWPORT_WIDTH="$DESIGN_VIEWPORT_WIDTH" VIEWPORT_HEIGHT="$DESIGN_VIEWPORT_HEIGHT" \
    ./scripts/screenshot.sh "$DESIGN_URL" "$DESIGN_STORAGE_STATE" "$DESIGN_PNG"
elif [[ -n "$SVG" ]]; then
  ./scripts/svg_to_png.sh "$SVG" "$DESIGN_PNG"
else
  echo "design の指定がありません。--svg か --design-url を指定してください。"
  exit 1
fi
# region agent log
log_ndjson "H4" "scripts/run.sh:44" "step_svg_to_png_done" "{\"exitCode\":\"$?\"}"
# endregion

# region agent log
log_ndjson "H4" "scripts/run.sh:48" "step_screenshot_start" "{}"
# endregion
if [[ -z "$URL" ]]; then
  echo "比較対象の URL が指定されていません。--url を指定してください。"
  exit 1
fi
FULL_PAGE="$FULL_PAGE" WAIT_MS="$WAIT_MS" \
VIEWPORT_WIDTH="$VIEWPORT_WIDTH" VIEWPORT_HEIGHT="$VIEWPORT_HEIGHT" \
  ./scripts/screenshot.sh "$URL" "$STORAGE_STATE" "$WEB_PNG"
# region agent log
log_ndjson "H4" "scripts/run.sh:51" "step_screenshot_done" "{\"exitCode\":\"$?\"}"
# endregion

# region agent log
log_ndjson "H4" "scripts/run.sh:55" "step_overlay_start" "{}"
# endregion
./scripts/overlay.sh "$WEB_PNG" "$DESIGN_PNG" "$OUT_DIR/overlay.png"
# region agent log
log_ndjson "H4" "scripts/run.sh:58" "step_overlay_done" "{\"exitCode\":\"$?\"}"
# endregion

# region agent log
log_ndjson "H4" "scripts/run.sh:62" "step_diff_start" "{}"
# endregion
./scripts/diff.sh "$DESIGN_PNG" "$WEB_PNG" "$OUT_DIR/diff.png" "$OUT_DIR/metrics.txt"
# region agent log
log_ndjson "H4" "scripts/run.sh:65" "step_diff_done" "{\"exitCode\":\"$?\"}"
# endregion

# region agent log
log_ndjson "H4" "scripts/run.sh:66" "step_color_start" "{}"
# endregion
./scripts/color_check.sh "$DESIGN_PNG" "$WEB_PNG" "$OUT_DIR"
# region agent log
log_ndjson "H4" "scripts/run.sh:69" "step_color_done" "{\"exitCode\":\"$?\"}"
# endregion

# region agent log
log_ndjson "H4" "scripts/run.sh:69" "step_report_start" "{}"
# endregion
./scripts/report.sh "$PR" "$OUT_DIR" "$CASE_ID"
# region agent log
log_ndjson "H4" "scripts/run.sh:72" "step_report_done" "{\"exitCode\":\"$?\"}"
# endregion

echo "UI layout check completed."
