#!/bin/bash
set -e
cd /workspace/hospital
/workspace/bin/Godot_v4.3-stable_linux.x86_64 --headless --path . --import >/dev/null 2>&1 || true
rm -rf build/web && mkdir -p build/web
/workspace/bin/Godot_v4.3-stable_linux.x86_64 --headless --path . --export-release "Web" build/web/index.html 2>&1 | grep -E "ERROR" || true
git -C /workspace/spike show origin/gh-pages:coi-serviceworker.js > build/web/coi-serviceworker.js
python3 tools/patch_html.py build/web/index.html
touch build/web/.nojekyll
echo "built $(du -sh build/web | cut -f1)"
