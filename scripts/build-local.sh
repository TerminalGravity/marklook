#!/usr/bin/env bash
# Local ad-hoc build for Macs with Swift 6.4 command-line tools and no signing team.
set -euo pipefail
cd "$(dirname "$0")/.."
./scripts/prepare-duckdb.sh
swift build -c release --disable-dependency-cache
app=build/local/MarkLook.app
ext="$app/Contents/PlugIns/MarkLookPreview.appex"
version=$(sed -n 's/.*MARKETING_VERSION: "\(.*\)"/\1/p' project.yml)
build=$(sed -n 's/.*CURRENT_PROJECT_VERSION: "\(.*\)"/\1/p' project.yml)
rm -rf "$app"
mkdir -p "$ext/Contents/MacOS" "$app/Contents/MacOS" "$app/Contents/Resources"
cp App/DuckDB-LICENSE.txt "$app/Contents/Resources/"

bundle() {
  local dir=$1 src=$2 name=$3 id=$4
  shift 4
  sed -e "s/\$(PRODUCT_MODULE_NAME)/$name/g;s/\$(EXECUTABLE_NAME)/$name/g;s/\$(PRODUCT_NAME)/$name/g" \
      -e "s/\$(PRODUCT_BUNDLE_IDENTIFIER)/$id/g;s/\$(DEVELOPMENT_LANGUAGE)/en/g" \
      -e "s/\$(MARKETING_VERSION)/$version/g;s/\$(CURRENT_PROJECT_VERSION)/$build/g" \
      "$src/Info.plist" > "$dir/Contents/Info.plist"
  plutil -lint "$dir/Contents/Info.plist"
  swiftc -parse-as-library -O -target "$(uname -m)-apple-macos13.0" -module-name "$name" \
    -I .build/release -I .build/release/include \
    -I .build/checkouts/swift-cmark/src/include -I .build/checkouts/swift-cmark/extensions/include \
    "$src"/*.swift .build/release/libMarkLookCore.a -lc++ -Xlinker -dead_strip "$@" -o "$dir/Contents/MacOS/$name"
  codesign --force -s - --timestamp=none --options runtime --entitlements "$src/$name.entitlements" "$dir"
}
bundle "$ext" Preview MarkLookPreview local.marklook.MarkLook.Preview -application-extension -Xlinker -e -Xlinker _NSExtensionMain
bundle "$app" App MarkLook local.marklook.MarkLook
codesign --verify --deep --strict "$app"
