#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"

# Keep the app in a temporary folder. Only the ZIP belongs in the project.
if [[ "${1:-}" != "--temporary-build" ]]; then
    exec /usr/bin/python3 - <<'PY'
import subprocess
import tempfile
with tempfile.TemporaryDirectory(prefix="Foldlet-") as folder:
    subprocess.run(["/bin/bash", "./build.sh", "--temporary-build", folder], check=True)
PY
fi

tmp="$2"
out="$tmp/Foldlet.app"
mkdir -p "$tmp/Foldlet.iconset" "$out/Contents/MacOS" "$out/Contents/Resources"
for suite in test layout_test; do
    xcrun clang -fobjc-arc -framework Cocoa "$suite.m" -o "$tmp/$suite"
    "$tmp/$suite"
done
xcrun clang -fobjc-arc -framework Cocoa icon.m -o "$tmp/icon"
"$tmp/icon" "$tmp/Foldlet.iconset"
iconutil -c icns "$tmp/Foldlet.iconset" -o "$out/Contents/Resources/Foldlet.icns"
cp Info.plist "$out/Contents/"
xcrun clang -fobjc-arc -O2 -framework Cocoa -framework Carbon main.m -o "$out/Contents/MacOS/Foldlet"
codesign --force --sign - --identifier local.foldlet.Menu "$out"
codesign --verify --deep --strict "$out"
ditto -c -k --norsrc --noextattr --noacl --keepParent "$out" "$tmp/Foldlet.zip"
unzip -tq "$tmp/Foldlet.zip"
mv "$tmp/Foldlet.zip" ./Foldlet.zip
echo "Built $PWD/Foldlet.zip"
