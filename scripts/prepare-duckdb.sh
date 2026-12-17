#!/usr/bin/env bash
# Package the official macOS static libraries for both SwiftPM and Xcode.
set -euo pipefail
cd "$(dirname "$0")/.."
version=2.0.1
output=build/CDuckDB.xcframework
if [[ -d "$output" && "$output" -nt scripts/prepare-duckdb.sh ]]; then exit 0; fi
mkdir -p build
tmp=$(mktemp -d "$PWD/build/duckdb.XXXXXX")
trap 'rm -rf "$tmp"' EXIT
for arch in arm64 amd64; do
  case "$arch" in
    arm64) digest=adaada35202db67d010b06277320aa700f1313d9997b549a948349c9fd749a41 ;;
    amd64) digest=c4458122a44182f8e790d2b1e731139d7f8437ce0b14fe5a0e461612979db76b ;;
  esac
  archive="$tmp/$arch.tar.gz"
  curl -fsSL --retry 3 "https://github.com/duckdb/duckdb/releases/download/v$version/duckdb-static-libs-osx-$arch.tar.gz" -o "$archive"
  echo "$digest  $archive" | shasum -a 256 -c -
  mkdir "$tmp/$arch"
  tar -xzf "$archive" -C "$tmp/$arch"
  xcrun libtool -static -no_warning_for_no_symbols -o "$tmp/$arch.a" \
    "$tmp/$arch"/lib{duckdb_static,core_functions_extension,parquet_extension,icu_extension}.a
done
xcrun lipo -create "$tmp/arm64.a" "$tmp/amd64.a" -output "$tmp/libCDuckDB.a"
mkdir "$tmp/include"
cp "$tmp/arm64"/{duckdb,duckdb_static_extension}.h "$tmp/include/"
cat > "$tmp/include/CDuckDB.h" <<'HEADER'
#include "duckdb.h"
#include "duckdb_static_extension.h"
int32_t duckdb_extension_core_functions_describe(duckdb_extension_descriptor *);
int32_t duckdb_extension_parquet_describe(duckdb_extension_descriptor *);
int32_t duckdb_extension_icu_describe(duckdb_extension_descriptor *);
HEADER
echo 'module CDuckDB { header "CDuckDB.h" export * }' > "$tmp/include/module.modulemap"
slice=macos-arm64_x86_64
dir="$tmp/CDuckDB.xcframework"
mkdir -p "$dir/$slice"
mv "$tmp/include" "$dir/$slice/Headers"
mv "$tmp/libCDuckDB.a" "$dir/$slice/"
cat > "$dir/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundlePackageType</key><string>XFWK</string>
<key>XCFrameworkFormatVersion</key><string>1.0</string>
<key>AvailableLibraries</key><array><dict>
<key>LibraryIdentifier</key><string>$slice</string>
<key>LibraryPath</key><string>libCDuckDB.a</string>
<key>HeadersPath</key><string>Headers</string>
<key>SupportedArchitectures</key><array><string>arm64</string><string>x86_64</string></array>
<key>SupportedPlatform</key><string>macos</string>
</dict></array></dict></plist>
PLIST
rm -rf "$output"
mv "$tmp/CDuckDB.xcframework" "$output"
