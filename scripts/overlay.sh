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

# region agent log
log_ndjson "H1" "scripts/overlay.sh:16" "overlay_start" \
  "{\"cwd\":\"$(json_escape "$(pwd)")\"}"
# endregion

# region agent log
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
convert_path="$(command -v convert 2>/dev/null || true)"
if [[ "$convert_path" =~ /Windows/[Ss]ystem32/convert$ ]]; then
  convert_path=""
fi
log_ndjson "H1" "scripts/overlay.sh:24" "tool_lookup" \
  "{\"magickPath\":\"$(json_escape "$magick_path")\",\"convertPath\":\"$(json_escape "$convert_path")\"}"
# endregion

WEB_PNG="${1:-out/web.png}"
DESIGN_PNG="${2:-out/svg.png}"
OUT_PNG="${3:-out/overlay.png}"

out_dir="$(dirname "$OUT_PNG")"
mkdir -p "$out_dir"

# region agent log
log_ndjson "H2" "scripts/overlay.sh:27" "overlay_inputs" \
  "{\"webPng\":\"$(json_escape "$WEB_PNG")\",\"designPng\":\"$(json_escape "$DESIGN_PNG")\"}"
# endregion

tool=""
if [[ -n "$magick_path" ]]; then
  tool="$magick_path"
elif [[ -n "$convert_path" ]]; then
  tool="$convert_path"
else
  # region agent log
  log_ndjson "H1" "scripts/overlay.sh:37" "no_imagemagick" \
    "{\"message\":\"magick/convert not found\"}"
  # endregion
  echo "ImageMagick が見つかりません。Windowsにインストールして PATH を通してください。"
  echo "例: set PATH=\"C:\\\\Program Files\\\\ImageMagick-7.1.1-Q16-HDRI\";%PATH%"
  exit 127
fi

# region agent log
log_ndjson "H1" "scripts/overlay.sh:45" "tool_selected" \
  "{\"tool\":\"$(json_escape "$tool")\"}"
# endregion

if "$tool" "$WEB_PNG" "$DESIGN_PNG" \
  -compose over -alpha set -define compose:args=50 \
  -composite "$OUT_PNG"; then
  # region agent log
  log_ndjson "H3" "scripts/overlay.sh:34" "overlay_success" \
    "{\"output\":\"$(json_escape "$OUT_PNG")\"}"
  # endregion
else
  # region agent log
  log_ndjson "H3" "scripts/overlay.sh:39" "overlay_failed" \
    "{\"exitCode\":\"$?\"}"
  # endregion
  exit 1
fi
