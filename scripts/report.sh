#!/bin/bash
PR="$1"
OUT_DIR="${2:-out}"
CASE_ID="$3"

REPORT_PATH="$OUT_DIR/report.md"
METRICS_PATH="$OUT_DIR/metrics.txt"

mkdir -p "$OUT_DIR"

cp templates/report.md "$REPORT_PATH"

if [ -n "$CASE_ID" ]; then
  echo "#### ケース" >> "$REPORT_PATH"
  echo "- ID: $CASE_ID" >> "$REPORT_PATH"
  echo "" >> "$REPORT_PATH"
fi

echo "- SVG/FigmaとWebの差分画像を生成しました" >> "$REPORT_PATH"
echo "- overlay.png / diff.png を参照してください" >> "$REPORT_PATH"

if [ -f "$METRICS_PATH" ]; then
  diff_pixels="$(grep '^diff_pixels=' "$METRICS_PATH" | cut -d= -f2)"
  image_width="$(grep '^image_width=' "$METRICS_PATH" | cut -d= -f2)"
  image_height="$(grep '^image_height=' "$METRICS_PATH" | cut -d= -f2)"
  if [ -n "$diff_pixels" ]; then
    echo "" >> "$REPORT_PATH"
    echo "#### メトリクス" >> "$REPORT_PATH"
    echo "- 差分ピクセル数: $diff_pixels" >> "$REPORT_PATH"
    if [ -n "$image_width" ] && [ -n "$image_height" ]; then
      total_pixels="$(awk "BEGIN {print $image_width * $image_height}")"
      diff_rate="$(awk "BEGIN {printf \"%.4f\", ($diff_pixels / $total_pixels) * 100}")"
      echo "- 画像サイズ: ${image_width}x${image_height}" >> "$REPORT_PATH"
      echo "- 差分率: ${diff_rate}%" >> "$REPORT_PATH"
    fi
  fi
fi

if [ -f "$OUT_DIR/colors_report.md" ]; then
  echo "" >> "$REPORT_PATH"
  cat "$OUT_DIR/colors_report.md" >> "$REPORT_PATH"
fi

if [ -n "$PR" ]; then
  gh pr comment "$PR" --body-file "$REPORT_PATH"
fi
