#!/usr/bin/env bash
# Generate docs/index.html from webroot/index.html and add the browser preview shim.
set -euo pipefail

cd "$(dirname "$0")"

src="webroot/index.html"
out="docs/index.html"
tmp="$out.tmp.$$"
trap 'rm -f "$tmp"' EXIT

awk '
  /<!-- preview-tag -->/ { print "    <span class=\"preview-tag\">Preview</span>"; next }
  /<!-- preview-note -->/ { print "  <p class=\"preview-note\">Preview only. Changes stay in this browser.</p>"; next }
  /<!-- preview-script -->/ { print "  <script src=\"preview.js\"></script>"; next }
  { print }
' "$src" > "$tmp"

mv "$tmp" "$out"
trap - EXIT
echo "$out"
