#!/bin/bash
# Build, patch and publish to GitHub Pages. Safe to re-run.
set -e
cd /workspace/hospital
./tools/build.sh
cd /workspace/hospital/build/web
rm -rf .git
git init -q && git config user.email "game@local" && git config user.name "build"
git add -A && git commit -q -m "web build $(date +%H%M)"
TOK=$(cat /tmp/ghtok); AUTH=$(printf 'mhmdalsbky155-code:%s' "$TOK" | base64 -w0)
git -c http.extraheader="AUTHORIZATION: basic $AUTH" push -f https://github.com/mhmdalsbky155-code/forgotten-ward.git HEAD:gh-pages
cd /workspace/hospital
git add -A && git commit -q -m "source $(date +%H%M)" || true
git -c http.extraheader="AUTHORIZATION: basic $AUTH" push -q https://github.com/mhmdalsbky155-code/forgotten-ward.git HEAD:main
echo "deployed"
