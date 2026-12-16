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

# Compilar siempre desde cero: evita restos de compilaciones anteriores.
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"

# Binario universal: Apple silicon e Intel.
slices=()
for arch in arm64 x86_64; do
  xcrun clang -target "$arch-apple-macos13.0" -fblocks -Wall -Wextra -Wno-unused-parameter \
    -c Sources/Device.c -o "$app/Contents/Device-$arch.o"
  xcrun clang -target "$arch-apple-macos13.0" -fobjc-arc -fblocks -Wall -Wextra -Wno-unused-parameter \
    -c Sources/Media.m -o "$app/Contents/Media-$arch.o"
  xcrun swiftc -swift-version 5 -O -target "$arch-apple-macos13.0" \
    -import-objc-header Sources/Bridge.h Sources/*.swift "$app/Contents/Device-$arch.o" "$app/Contents/Media-$arch.o" \
    -framework CoreGraphics -framework CoreAudio -framework Foundation -framework AppKit -framework UserNotifications -o "$app/Contents/KAI-$arch"
  slices+=("$app/Contents/KAI-$arch")
  rm "$app/Contents/Device-$arch.o" "$app/Contents/Media-$arch.o"
done
xcrun lipo -create -output "$app/Contents/MacOS/KAI Trackpad" "${slices[@]}"
rm -f "${slices[@]}"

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
<key>CFBundleVersion</key><string>1.3.1</string>
<key>CFBundleShortVersionString</key><string>1.3.1</string>
<key>CFBundleInfoDictionaryVersion</key><string>6.0</string>
<key>LSMinimumSystemVersion</key><string>13.0</string>
<key>LSApplicationCategoryType</key><string>public.app-category.utilities</string>
<key>NSHighResolutionCapable</key><true/>
<key>NSHumanReadableCopyright</key><string>© 2026 Samuel Domínguez Irizar · MIT</string>
</dict></plist>
PLIST

# Firma: con un certificado local la identidad no cambia entre compilaciones y
# macOS conserva el permiso de Accesibilidad; sin él se firma ad-hoc (cdhash nuevo
# en cada compilación, y el permiso hay que darlo otra vez).
identity="${KAI_TRACKPAD_IDENTITY:--}"
if [[ "$identity" == "-" ]] && security find-identity -p codesigning 2>/dev/null | grep -q '"KAI Trackpad Local"'; then
  identity="KAI Trackpad Local"
fi
echo "Firmando con: $identity"

# iCloud/Finder may leave metadata that breaks codesign.
signed=0
for attempt in 1 2 3; do
  xattr -cr "$app" 2>/dev/null || true
  if codesign --force --sign "$identity" "$app"; then
    codesign --verify --strict "$app"
    signed=1
    break
  fi
done
(( signed )) || { echo "No se pudo firmar $app" >&2; exit 1; }

if (( install_app )); then
  pkill -f "/Applications/KAI Trackpad.app/Contents/MacOS" 2>/dev/null || true
  rm -rf "$dest"
  ditto "$app" "$dest"
  xattr -cr "$dest" 2>/dev/null || true
  codesign --force --sign "$identity" "$dest"
  codesign --verify --strict "$dest"
  echo "Instalada en $dest"
else
  echo "Compilada en $PWD/$app"
fi
