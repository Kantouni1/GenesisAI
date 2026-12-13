#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
bash build-engine.sh
xcodebuild -project GenesisAI.xcodeproj -scheme GenesisAI -configuration Release -sdk iphoneos -destination 'generic/platform=iOS' -derivedDataPath "$PWD/.build/app" CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO IPHONEOS_DEPLOYMENT_TARGET=15.5 build
app=.build/app/Build/Products/Release-iphoneos/GenesisAI.app
[ -f "$app/GenesisAI" ]
/usr/libexec/PlistBuddy -c 'Print :MinimumOSVersion' "$app/Info.plist" | grep -Fx '15.5'
mkdir -p dist .build/package
rm -rf .build/package/Payload
mkdir .build/package/Payload
cp -R "$app" .build/package/Payload/
rm -f dist/GenesisAI-unsigned.ipa
(cd .build/package && /usr/bin/zip -qr ../../dist/GenesisAI-unsigned.ipa Payload)
shasum -a 256 dist/GenesisAI-unsigned.ipa > dist/SHA256.txt
printf 'Unsigned IPA: requires compatible signing before installation.\n'
