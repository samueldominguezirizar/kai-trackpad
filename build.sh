#!/bin/zsh
# Compila KAI Trackpad.app a partir de Sources/ y la firma en local.
#   ./build.sh              compila e instala en /Applications
#   ./build.sh --no-install solo compila en esta carpeta
set -eu
cd -- "${0:A:h}"

app="KAI Trackpad.app"
dest="/Applications/$app"
install_app=1
[[ "${1:-}" == "--no-install" ]] && install_app=0

mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
xcrun clang -fblocks -Wall -Wextra -Wno-unused-parameter -c Sources/Device.c -o "$app/Contents/Device.o"
xcrun swiftc -swift-version 5 -O -import-objc-header Sources/Device.h Sources/*.swift \
  "$app/Contents/Device.o" -framework CoreGraphics -framework CoreAudio \
  -o "$app/Contents/MacOS/KAI Trackpad"
rm "$app/Contents/Device.o"

cp Resources/AppIcon.icns "$app/Contents/Resources/AppIcon.icns"
cat > "$app/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>local.kai.trackpad</string>
<key>CFBundleExecutable</key><string>KAI Trackpad</string>
<key>CFBundleName</key><string>KAI Trackpad</string>
<key>CFBundleDisplayName</key><string>KAI Trackpad</string>
<key>CFBundleIconFile</key><string>AppIcon</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleVersion</key><string>1.2.0</string>
<key>CFBundleShortVersionString</key><string>1.2.0</string>
<key>CFBundleInfoDictionaryVersion</key><string>6.0</string>
<key>LSMinimumSystemVersion</key><string>13.0</string>
<key>LSApplicationCategoryType</key><string>public.app-category.utilities</string>
<key>NSHighResolutionCapable</key><true/>
<key>NSHumanReadableCopyright</key><string>MIT · Samuel Domínguez Irizar</string>
</dict></plist>
PLIST

# iCloud/Finder may leave metadata that breaks codesign.
for attempt in 1 2 3; do
  xattr -cr "$app" 2>/dev/null || true
  if codesign --force --sign - "$app"; then
    codesign --verify --strict "$app"
    break
  fi
done

if (( install_app )); then
  pkill -f "/Applications/KAI Trackpad.app/Contents/MacOS" 2>/dev/null || true
  rm -rf "$dest"
  ditto "$app" "$dest"
  xattr -cr "$dest" 2>/dev/null || true
  codesign --force --sign - "$dest"
  codesign --verify --strict "$dest"
  echo "Instalada en $dest"
else
  echo "Compilada en $PWD/$app"
fi
