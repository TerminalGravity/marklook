#!/usr/bin/env bash
# Rewrites the content-type lists in project.yml from Sources/MarkLookCore/Supported.swift.
set -euo pipefail
cd "$(dirname "$0")/.."
exts=$(sed -n '/static let extensions/,/]/p' Sources/MarkLookCore/Supported.swift | grep -oE '"[a-z0-9]+"' | tr -d '"' | tr '\n' ' ')
ids=$(swift - $exts <<'SWIFT'
import UniformTypeIdentifiers
var seen = Set<String>()
for e in CommandLine.arguments.dropFirst() {
    guard let t = UTType(filenameExtension: e) else { continue }
    // .mts is AVCHD camera video on macOS; never claim it.
    if t.identifier == "public.avchd-mpeg-2-transport-stream" { continue }
    if seen.insert(t.identifier).inserted { print(t.identifier) }
}
for id in ["public.plain-text", "public.source-code", "public.script", "public.delimited-values-text"] where seen.insert(id).inserted { print(id) }
SWIFT
)
python3 - "$ids" <<'PY'
import re, sys
ids = sys.argv[1].split()
wild = ["public.data", "public.content", "public.unix-executable"]
def block(indent, items):
    return "".join(f"{indent}- {t}\n" for t in items)
s = open("project.yml").read()
s = re.sub(r"(            QLSupportedContentTypes:\n)(?:              - .*\n)+", lambda m: m.group(1) + block("              ", ids + wild), s)
s = re.sub(r"(            LSItemContentTypes:\n)(?:              - .*\n)+", lambda m: m.group(1) + block("              ", ids), s)
s = re.sub(r"(            NSSendFileTypes:\n)(?:              - .*\n)+", lambda m: m.group(1) + block("              ", ids + ["public.data", "public.unix-executable"]), s)
open("project.yml", "w").write(s)
print(f"{len(ids)} types, plus wildcards for Quick Look and the service")
PY
