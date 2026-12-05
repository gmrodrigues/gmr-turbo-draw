#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname -- "$0")/.."
./bin/package.sh
mkdir -p dist/web dist/windows dist/macos dist/release
for target in Web 'Windows x86_64' 'macOS Universal'; do
  case "$target" in
    Web) output=dist/web/index.html ;;
    'Windows x86_64') output=dist/windows/TurboDraw.exe ;;
    *) output=dist/macos/TurboDraw.zip ;;
  esac
  if ! godot --headless --path . --export-release "$target" "$output" > .local/export-release.txt 2>&1; then
    cat .local/export-release.txt
    exit 1
  fi
  cat .local/export-release.txt
  if rg -q '^(SCRIPT ERROR:|ERROR:)' .local/export-release.txt; then exit 1; fi
done
zip -j -g dist/macos/TurboDraw.zip packaging/LEIA-ME.txt packaging/GODOT-LICENSE.txt packaging/GODOT-COPYRIGHT.txt
cp dist/macos/TurboDraw.zip dist/release/TurboDraw-macOS-universal.zip
cp packaging/{LEIA-ME.txt,GODOT-LICENSE.txt,GODOT-COPYRIGHT.txt} dist/windows/
(cd dist/windows && zip -qr ../release/TurboDraw-Windows-x86_64.zip .)
cp dist/turbo-draw-linux-x86_64.tar.xz dist/release/
appdir=dist/TurboDraw.AppDir
mkdir -p "$appdir/usr/bin" "$appdir/usr/share/licenses/turbo-draw"
cp dist/turbo-draw-linux-x86_64/turbo-draw "$appdir/usr/bin/"
cp packaging/turbo-draw.desktop packaging/turbo-draw.svg "$appdir/"
cp packaging/GODOT-* "$appdir/usr/share/licenses/turbo-draw/"
cat > "$appdir/AppRun" <<'EOF'
#!/bin/sh
app_root=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
exec "$app_root/usr/bin/turbo-draw" "$@"
EOF
chmod +x "$appdir/AppRun" "$appdir/usr/bin/turbo-draw"
curl -fL --retry 3 https://github.com/AppImage/appimagetool/releases/download/1.9.1/appimagetool-x86_64.AppImage -o .local/appimagetool
printf '%s  %s\n' ed4ce84f0d9caff66f50bcca6ff6f35aae54ce8135408b3fa33abfc3cb384eb0 .local/appimagetool | sha256sum --check
chmod +x .local/appimagetool
ARCH=x86_64 .local/appimagetool --appimage-extract-and-run --no-appstream "$appdir" dist/release/TurboDraw-Linux-x86_64.AppImage
(cd dist/release && sha256sum ./*.zip ./*.AppImage ./*.tar.xz > SHA256SUMS)
touch dist/web/.nojekyll
cp dist/release/SHA256SUMS dist/web/
