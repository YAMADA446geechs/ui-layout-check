#!/bin/bash
set -e

DESIGN_PNG="$1"
WEB_PNG="$2"
OUT_DIR="${3:-out}"

SUMMARY_PATH="$OUT_DIR/colors_report.md"
DESIGN_COLORS="$OUT_DIR/colors_design.txt"
WEB_COLORS="$OUT_DIR/colors_web.txt"

mkdir -p "$OUT_DIR"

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
if [[ -z "$magick_path" ]]; then
  echo "ImageMagick が見つかりません。colors_report.md を生成できませんでした。"
  exit 0
fi

extract_colors() {
  local input="$1"
  local output="$2"
  "$magick_path" "$input" -alpha off -colors 8 -format "%c\n" histogram:info:- | \
    awk 'match($0, /^[ ]*([0-9]+):/, c) && match($0, /#([0-9A-Fa-f]{6})/, h) {print c[1], toupper(h[1])}' | \
    sort -nr | head -n 8 > "$output"
}

extract_colors "$DESIGN_PNG" "$DESIGN_COLORS"
extract_colors "$WEB_PNG" "$WEB_COLORS"

{
  echo "#### 色比較（上位8色）"
  echo ""
  echo "##### 設計側"
  awk '{printf "- #%s (%s)\n", $2, $1}' "$DESIGN_COLORS"
  echo ""
  echo "##### Web側"
  awk '{printf "- #%s (%s)\n", $2, $1}' "$WEB_COLORS"
  echo ""
  echo "##### 共通色"
  awk 'NR==FNR{seen[$2]=1; next} seen[$2]{print "- #"$2}' "$DESIGN_COLORS" "$WEB_COLORS"
  echo ""
  echo "##### 設計のみ"
  awk 'NR==FNR{seen[$2]=1; next} !seen[$2]{print "- #"$2}' "$WEB_COLORS" "$DESIGN_COLORS"
  echo ""
  echo "##### Webのみ"
  awk 'NR==FNR{seen[$2]=1; next} !seen[$2]{print "- #"$2}' "$DESIGN_COLORS" "$WEB_COLORS"
} > "$SUMMARY_PATH"
