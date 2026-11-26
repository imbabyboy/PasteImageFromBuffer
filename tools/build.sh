#!/bin/bash
# Сборка PasteImage.app (Apple Silicon + Intel), dist/PasteImage.dmg и dist/PasteImage.zip.
#   tools/build.sh             собрать
#   tools/build.sh --install   собрать и поставить в /Applications с перезапуском
set -euo pipefail
cd "$(dirname "$0")/.."

VERSION=$(tr -d '[:space:]' < VERSION)
BUNDLE_ID="io.github.imbabyboy.pasteimage"
B=build
APP="$B/PasteImage.app"
rm -rf "$B" dist
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" dist

echo "→ Иконка"
swift tools/makeicon.swift "$B/icon.png"
IS="$B/AppIcon.iconset"
mkdir -p "$IS"
for s in 16 32 128 256 512; do
  sips -z $s $s "$B/icon.png" --out "$IS/icon_${s}x${s}.png" >/dev/null
  sips -z $((s * 2)) $((s * 2)) "$B/icon.png" --out "$IS/icon_${s}x${s}@2x.png" >/dev/null
done
iconutil -c icns "$IS" -o "$APP/Contents/Resources/AppIcon.icns"

echo "→ Бинарник"
for arch in arm64 x86_64; do
  swiftc -O -target "$arch-apple-macos13" Sources/PasteImage.swift -o "$B/PasteImage-$arch"
done
lipo -create "$B/PasteImage-arm64" "$B/PasteImage-x86_64" -output "$APP/Contents/MacOS/PasteImage"

cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>CFBundleIdentifier</key><string>$BUNDLE_ID</string>
	<key>CFBundleName</key><string>PasteImage</string>
	<key>CFBundleDisplayName</key><string>PasteImage</string>
	<key>CFBundleExecutable</key><string>PasteImage</string>
	<key>CFBundleIconFile</key><string>AppIcon</string>
	<key>CFBundlePackageType</key><string>APPL</string>
	<key>CFBundleShortVersionString</key><string>$VERSION</string>
	<key>CFBundleVersion</key><string>$VERSION</string>
	<key>LSMinimumSystemVersion</key><string>13.0</string>
	<key>LSUIElement</key><true/>
	<key>NSHighResolutionCapable</key><true/>
	<key>NSHumanReadableCopyright</key><string>MIT License · github.com/imbabyboy/PasteImageFromBuffer</string>
	<key>NSAppleEventsUsageDescription</key><string>Чтобы узнать, какая папка открыта в Finder, и сохранить туда картинку.</string>
</dict>
</plist>
PLIST
codesign --force --deep --sign - "$APP"

echo "→ dmg и zip"
ST="$B/dmg"
mkdir -p "$ST"
cp -R "$APP" "$ST/"
ln -s /Applications "$ST/Applications"
# На раннерах GitHub hdiutil иногда отвечает «Resource busy» — пробуем ещё раз.
for i in 1 2 3; do
  hdiutil create -volname PasteImage -srcfolder "$ST" -ov -format UDZO dist/PasteImage.dmg >/dev/null && break
  [ "$i" = 3 ] && exit 1
  sleep 3
done
ditto -c -k --keepParent "$APP" dist/PasteImage.zip

echo "Готово: PasteImage $VERSION → dist/PasteImage.dmg, dist/PasteImage.zip"

if [ "${1:-}" = "--install" ]; then
  pkill -x PasteImage || true
  rm -rf /Applications/PasteImage.app
  cp -R "$APP" /Applications/
  open /Applications/PasteImage.app
  echo "Установлено в /Applications. Доступ в «Универсальном доступе» после пересборки нужно выдать заново."
fi
