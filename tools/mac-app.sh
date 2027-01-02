#!/usr/bin/env bash
# Makes dist/Scarlet.app and dist/Scarlet-VERSION-mac-arm64.dmg out of a program that was built before, on a Mac:
#   blood build --release --opt z --lto full --strip-blame -o scarlet scarlet.main && bash tools/mac-app.sh scarlet
# The signature is one without a name ("ad hoc"): every program for Apple's own processors needs at least that. macOS warns of it all the
# same, as README.md says; STATUS.md says what an account with Apple would change.
set -euo pipefail
program=$(cd "$(dirname "$1")" && pwd)/$(basename "$1")
cd "$(dirname "$0")/.."
id=io.github.parthchilwerwar.scarlet
version=$(sed -n 's/^ *version: "\(.*\)"$/\1/p' package.blood | head -1)
app=dist/Scarlet.app
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
rm -rf "$app"; mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp "$program" "$app/Contents/MacOS/Scarlet"
cp -R fonts licenses "$app/Contents/Resources/"
cp LICENSE "$app/Contents/Resources/licenses/Scarlet-LICENSE.txt"
# Languages that were put beside the program.
for w in words/*.json words/*.txt; do [ -f "$w" ] && [ "$w" != words/template.txt ] && mkdir -p "$app/Contents/Resources/words" && cp "$w" "$app/Contents/Resources/words/"; done || true

# The signs on a Mac leave a tenth of the room free at each side.
mkdir "$tmp/i.iconset"
cat > "$tmp/icon.js" <<'JS'
ObjC.import('AppKit');
function run(a) {
  const from = $.NSImage.alloc.initWithContentsOfFile(a[0]);
  for (const [name, n] of [['16x16', 16], ['16x16@2x', 32], ['32x32', 32], ['32x32@2x', 64], ['128x128', 128], ['128x128@2x', 256], ['256x256', 256], ['256x256@2x', 512], ['512x512', 512], ['512x512@2x', 1024]]) {
    const r = $.NSBitmapImageRep.alloc.initWithBitmapDataPlanesPixelsWidePixelsHighBitsPerSampleSamplesPerPixelHasAlphaIsPlanarColorSpaceNameBytesPerRowBitsPerPixel(null, n, n, 8, 4, true, false, $.NSCalibratedRGBColorSpace, 0, 0);
    const g = $.NSGraphicsContext.graphicsContextWithBitmapImageRep(r);
    $.NSGraphicsContext.setCurrentContext(g);
    g.imageInterpolation = 3;
    const side = n * 824 / 1024 * 512 / 480, at = (n - side) / 2;
    from.drawInRectFromRectOperationFraction($.NSMakeRect(at, at, side, side), $.NSZeroRect, 2, 1);
    g.flushGraphics;
    r.representationUsingTypeProperties(4, $()).writeToFileAtomically(a[1] + '/icon_' + name + '.png', true);
  }
}
JS
osascript -l JavaScript "$tmp/icon.js" "$PWD/assets/scarlet.png" "$tmp/i.iconset" > /dev/null
iconutil -c icns "$tmp/i.iconset" -o "$app/Contents/Resources/Scarlet.icns"

cat > "$app/Contents/Info.plist" <<P
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleIdentifier</key><string>$id</string>
  <key>CFBundleName</key><string>Scarlet</string>
  <key>CFBundleDisplayName</key><string>Scarlet</string>
  <key>CFBundleExecutable</key><string>Scarlet</string>
  <key>CFBundleIconFile</key><string>Scarlet</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleInfoDictionaryVersion</key><string>6.0</string>
  <key>CFBundleShortVersionString</key><string>$version</string>
  <key>CFBundleVersion</key><string>$version</string>
  <key>LSMinimumSystemVersion</key><string>15.0</string>
  <key>LSApplicationCategoryType</key><string>public.app-category.developer-tools</string>
  <key>NSHighResolutionCapable</key><true/>
  <key>NSPrincipalClass</key><string>NSApplication</string>
  <key>NSMicrophoneUsageDescription</key><string>Scarlet turns what you say into text for the message box. It listens only while the window shows it, and nothing of it leaves this Mac.</string>
  <key>NSDocumentsFolderUsageDescription</key><string>A folder that you open in Scarlet is there, or one that was open last.</string>
  <key>NSDesktopFolderUsageDescription</key><string>A folder that you open in Scarlet is there, or one that was open last.</string>
  <key>NSDownloadsFolderUsageDescription</key><string>A folder that you open in Scarlet is there, or one that was open last.</string>
  <key>NSRemovableVolumesUsageDescription</key><string>A folder that you open in Scarlet is there, or one that was open last.</string>
  <key>NSNetworkVolumesUsageDescription</key><string>A folder that you open in Scarlet is there, or one that was open last.</string>
  <key>NSLocalNetworkUsageDescription</key><string>A model that you set up runs on another computer in your network, or a program in Scarlet's terminal wants to reach one.</string>
  <key>NSAppleEventsUsageDescription</key><string>A program in Scarlet's terminal wants to control another app.</string>
  <key>NSHumanReadableCopyright</key><string>© 2026 parthchilwerwar. MIT License.</string>
  <key>CFBundleDocumentTypes</key><array>
    <dict><key>CFBundleTypeName</key><string>Folder</string><key>CFBundleTypeRole</key><string>Editor</string><key>LSHandlerRank</key><string>Alternate</string>
      <key>LSItemContentTypes</key><array><string>public.folder</string></array></dict>
    <dict><key>CFBundleTypeName</key><string>Text</string><key>CFBundleTypeRole</key><string>Editor</string><key>LSHandlerRank</key><string>Alternate</string>
      <key>LSItemContentTypes</key><array><string>public.text</string><string>public.source-code</string><string>public.script</string><string>public.json</string><string>public.xml</string></array></dict>
  </array>
</dict></plist>
P
plutil -lint "$app/Contents/Info.plist"

# macOS lets a program read its own entry in the Keychain when it is the one that made it. Without a name in the signature that would be this very
# build; so it is said here that the identifier decides, and a new version isn't asked for a password.
codesign --force --sign - --identifier "$id" -r="designated => identifier \"$id\"" "$app"
codesign --verify --strict --verbose=2 "$app"

name="Scarlet-$version-mac-$(uname -m)"
rm -f "dist/$name.dmg"
mkdir "$tmp/disk"; cp -R "$app" "$tmp/disk/"; ln -s /Applications "$tmp/disk/Applications"
hdiutil create -quiet -volname Scarlet -srcfolder "$tmp/disk" -format ULFO "dist/$name.dmg"
echo "program: $(stat -f %z "$app/Contents/MacOS/Scarlet") bytes; app: $(find "$app" -type f -exec stat -f %z {} + | awk '{ n += $1 } END { print n }') bytes; $name.dmg: $(stat -f %z "dist/$name.dmg") bytes"
