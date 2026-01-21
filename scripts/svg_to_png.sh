#!/bin/bash
set -e

SVG="$1"
OUT="${2:-out/svg.png}"

out_dir="$(dirname "$OUT")"
mkdir -p "$out_dir"

inkscape_cmd="inkscape"
if ! command -v inkscape >/dev/null 2>&1; then
  if [[ -x "/c/Program Files/Inkscape/bin/Inkscape.com" ]]; then
    inkscape_cmd="/c/Program Files/Inkscape/bin/Inkscape.com"
  elif [[ -x "/c/Program Files/Inkscape/bin/Inkscape.exe" ]]; then
    inkscape_cmd="/c/Program Files/Inkscape/bin/Inkscape.exe"
  fi
fi

if ! command -v "$inkscape_cmd" >/dev/null 2>&1 && [[ ! -x "$inkscape_cmd" ]]; then
  echo "Inkscape が見つかりません。PATH を通すか、Windows にインストールしてください。"
  exit 127
fi

if "$inkscape_cmd" --help | grep -q -- "--export-type"; then
  # Inkscape 1.x
  "$inkscape_cmd" "$SVG" \
    --export-type=png \
    --export-filename="$OUT"
else
  # Inkscape 0.92系
  "$inkscape_cmd" "$SVG" \
    --export-png="$OUT"
fi
