#!/bin/bash
set -e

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

DESIGN_PNG="${1:-out/svg.png}"
WEB_PNG="${2:-out/web.png}"
OUT_PNG="${3:-out/diff.png}"
METRICS_PATH="${4:-out/metrics.txt}"

out_dir="$(dirname "$OUT_PNG")"
mkdir -p "$out_dir"

# region agent log
compare_path="$(command -v compare 2>/dev/null || true)"
magick_path="$(command -v magick 2>/dev/null || true)"
if [[ -z "$magick_path" ]]; then
  magick_path="$(command -v magick.exe 2>/dev/null || true)"
fi
if [[ -z "$magick_path" ]]; then
  for candidate in /c/Program\ Files/ImageMagick-*/magick.exe; do
    if [[ -f "$candidate" ]]; then
      magick_path="$candidate"
      break
    fi
  done
fi
identify_path="$(command -v identify 2>/dev/null || true)"
log_ndjson "H7" "scripts/diff.sh:24" "compare_lookup" \
  "{\"comparePath\":\"$(json_escape "$compare_path")\",\"magickPath\":\"$(json_escape "$magick_path")\",\"identifyPath\":\"$(json_escape "$identify_path")\"}"
# endregion

tool_mode=""
if [[ -n "$compare_path" ]]; then
  tool_mode="compare"
  tool="$compare_path"
elif [[ -n "$magick_path" ]]; then
  tool_mode="magick"
  tool="$magick_path"
else
  # region agent log
  log_ndjson "H7" "scripts/diff.sh:33" "compare_not_found" \
    "{\"message\":\"compare/magick not found\"}"
  # endregion
  echo "ImageMagick が見つかりません。Windowsにインストールして PATH を通してください。"
  echo "例: set PATH=\"C:\\\\Program Files\\\\ImageMagick-7.1.1-Q16-HDRI\";%PATH%"
  exit 127
fi

# region agent log
log_ndjson "H7" "scripts/diff.sh:40" "compare_selected" \
  "{\"tool\":\"$(json_escape "$tool")\"}"
# endregion

if [[ "$tool_mode" == "compare" ]]; then
  metric_value="$("$tool" -metric AE \
    "$DESIGN_PNG" "$WEB_PNG" \
    "$OUT_PNG" 2>&1 >/dev/null || true)"
else
  metric_value="$("$tool" compare -metric AE \
    "$DESIGN_PNG" "$WEB_PNG" \
    "$OUT_PNG" 2>&1 >/dev/null || true)"
fi

width=""
height=""
if [[ -n "$identify_path" ]]; then
  size="$("$identify_path" -format "%w %h" "$WEB_PNG" 2>/dev/null || true)"
  width="$(echo "$size" | awk '{print $1}')"
  height="$(echo "$size" | awk '{print $2}')"
elif [[ -n "$magick_path" ]]; then
  size="$("$magick_path" identify -format "%w %h" "$WEB_PNG" 2>/dev/null || true)"
  width="$(echo "$size" | awk '{print $1}')"
  height="$(echo "$size" | awk '{print $2}')"
fi

{
  echo "diff_pixels=$metric_value"
  if [[ -n "$width" ]] && [[ -n "$height" ]]; then
    echo "image_width=$width"
    echo "image_height=$height"
  fi
} > "$METRICS_PATH"
