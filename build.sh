#!/usr/bin/env bash
# Package the module files into dist/vibschedule-<version>.zip.
set -euo pipefail

cd "$(dirname "$0")"
version=$(sed -n 's/^version=//p' module.prop | head -n 1)
out="dist/vibschedule-${version}.zip"
rm -f "$out"
mkdir -p dist
zip -qr "$out" module.prop common.sh daemon.sh service.sh uninstall.sh vibctl webroot README.md LICENSE
echo "$out"
