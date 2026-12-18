#!/bin/bash
# RoboCADer TEST SITE: double-click this file in Finder to start it.
# It serves this folder at http://localhost:3000, which always uses the TEST
# database (robocader-test) and shows a yellow TEST SITE bar. It cannot reach
# the live database: js/api.js refuses to start if it is pointed there.
# Close this window (or press Ctrl+C) to stop the test site.
cd "$(dirname "$0")" || exit 1

echo "Getting the latest test version from GitHub..."
if command -v git >/dev/null 2>&1 && [ -d .git ]; then
  git checkout -q test 2>/dev/null && git pull -q --ff-only origin test \
    || echo "(Could not update; starting the copy already here.)"
fi

if lsof -i :3000 >/dev/null 2>&1; then
  echo "Something is already using port 3000. Opening it in the browser."
else
  python3 -m http.server 3000 --bind 127.0.0.1 >/dev/null 2>&1 &
  SERVER=$!
  trap 'kill $SERVER 2>/dev/null' EXIT
  sleep 1
fi

open "http://localhost:3000/"
echo
echo "RoboCADer TEST SITE is running at http://localhost:3000"
echo "Close this window to stop it."
wait
