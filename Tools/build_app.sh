#!/bin/zsh
# Compila em release e monta "build/G2Nu Editor.app" (sem Xcode).
set -euo pipefail
cd "$(dirname "$0")/.."
swift build -c release --product G2NuEditor
BIN="$(swift build -c release --show-bin-path)/G2NuEditor"
APP="build/G2Nu Editor.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/G2NuEditor"
cp Resources/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
# Idiomas: português do Brasil (texto-fonte) e inglês. Textos do Info.plist traduzidos por idioma.
cp -R Resources/Localization/*.lproj "$APP/Contents/Resources/"
cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleName</key><string>G2Nu Editor</string>
  <key>CFBundleDisplayName</key><string>G2Nu Editor</string>
  <key>CFBundleIdentifier</key><string>io.github.filipe-vieiras.g2nu-editor</string>
  <key>CFBundleExecutable</key><string>G2NuEditor</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleIconFile</key><string>AppIcon</string>
  <key>CFBundleShortVersionString</key><string>1.0.0</string>
  <key>CFBundleVersion</key><string>1</string>
  <key>LSMinimumSystemVersion</key><string>14.0</string>
  <key>NSAudioCaptureUsageDescription</key><string>Para escutar o clipe que está tocando no app e montar um timbre parecido na pedaleira. Nada é gravado.</string>
  <key>NSHighResolutionCapable</key><true/>
  <key>CFBundleDevelopmentRegion</key><string>pt-BR</string>
  <key>CFBundleLocalizations</key><array><string>pt-BR</string><string>en</string></array>
  <key>CFBundleAllowMixedLocalizations</key><true/>
</dict></plist>
PLIST
codesign --force --sign - "$APP"
echo "Pronto: $APP"
