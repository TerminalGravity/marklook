#!/usr/bin/env bash
# Builds MarkLook.app and installs it into /Applications.
set -euo pipefail
cd "$(dirname "$0")/.."

if [ "${1:-}" = --local ]; then
  ./scripts/build-local.sh
  app=build/local/MarkLook.app
else
  if [ -z "${MARKLOOK_TEAM:-}" ]; then
    IDENTITY=$(security find-identity -v -p codesigning | sed -n 's/.*"\(Apple Development: .*\)"/\1/p' | head -1)
    if [ -n "$IDENTITY" ]; then
      MARKLOOK_TEAM=$(security find-certificate -c "$IDENTITY" -p 2>/dev/null \
        | openssl x509 -noout -subject 2>/dev/null | sed -n 's/.*OU=\([A-Z0-9]*\).*/\1/p')
    fi
  fi
  if [ -z "${MARKLOOK_TEAM:-}" ]; then
    echo "No Apple Development certificate found. Set MARKLOOK_TEAM to your team ID." >&2
    exit 1
  fi
  export MARKLOOK_TEAM

  ./scripts/prepare-duckdb.sh
  xcodegen generate --quiet
  xcodebuild -project MarkLook.xcodeproj -scheme MarkLook -configuration Release \
    -derivedDataPath build/dd -quiet build

  app=build/dd/Build/Products/Release/MarkLook.app
fi

codesign --verify --deep --strict "$app"
rm -rf /Applications/MarkLook.app
ditto "$app" /Applications/MarkLook.app

LSREGISTER=/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister
"$LSREGISTER" -f -R -trusted /Applications/MarkLook.app
pluginkit -a /Applications/MarkLook.app/Contents/PlugIns/MarkLookPreview.appex
pluginkit -e use -i local.marklook.MarkLook.Preview
qlmanage -r >/dev/null 2>&1
qlmanage -r cache >/dev/null 2>&1
echo "Installed. Select a .parquet or .md file in Finder and press Space."
