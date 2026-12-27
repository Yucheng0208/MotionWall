#!/bin/bash
# Packs dist/MotionWall.app into dist/MotionWall.dmg. Run Scripts/build-app.sh first.
# Needs Python 3.11 or later; dmgbuild is installed into .build, not system-wide.
set -euo pipefail
cd "$(dirname "$0")/.."

[[ -d dist/MotionWall.app ]] || { echo "Run Scripts/build-app.sh first." >&2; exit 1; }
VENV=.build/dmg-venv
[[ -x "$VENV/bin/dmgbuild" ]] || {
    python3 -m venv "$VENV"
    "$VENV/bin/pip" install --quiet --disable-pip-version-check dmgbuild==2.0.0
}
rm -f dist/MotionWall.dmg
"$VENV/bin/dmgbuild" -s Scripts/dmg-settings.py MotionWall dist/MotionWall.dmg >/dev/null
hdiutil verify -quiet dist/MotionWall.dmg
echo "Built dist/MotionWall.dmg"
