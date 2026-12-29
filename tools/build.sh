#!/bin/bash
set -e
cd /workspace/hospital
/workspace/bin/Godot_v4.3-stable_linux.x86_64 --headless --path . --import >/dev/null 2>&1 || true
rm -rf build/web && mkdir -p build/web
/workspace/bin/Godot_v4.3-stable_linux.x86_64 --headless --path . --export-release "Web" build/web/index.html 2>&1 | grep -E "ERROR" || true
git -C /workspace/spike show origin/gh-pages:coi-serviceworker.js > build/web/coi-serviceworker.js
python3 tools/patch_html.py build/web/index.html
# version the engine files so GitHub Pages' 10 minute cache cannot serve a stale mix
cd build/web
V=$(date +%s)
mv index.js game-$V.js
mv index.wasm game-$V.wasm
mv index.pck game-$V.pck
if [ -f index.audio.worklet.js ]; then mv index.audio.worklet.js game-$V.audio.worklet.js; fi
if [ -f index.worker.js ]; then cp index.worker.js game-$V.worker.js; fi
sed -i "s/index\.audio\.worklet\.js/game-$V.audio.worklet.js/g; s/\"executable\":\"index\"/\"executable\":\"game-$V\"/; s/index\.pck/game-$V.pck/g; s/src=\"index\.js\"/src=\"game-$V.js\"/g" index.html
echo "versioned game-$V"
cd /workspace/hospital
touch build/web/.nojekyll
echo "built $(du -sh build/web | cut -f1)"
