#!/usr/bin/env bash
# Renders docs/samples with the marklook CLI and takes light and dark screenshots with agent-browser.
# The window frame (scripts/shots/frame.html) is an illustration; the content is MarkLook's real HTML output.
set -euo pipefail
cd "$(dirname "$0")/.."
root=$PWD
version=$(sed -n 's/.*MARKETING_VERSION: "\(.*\)"/\1/p' project.yml)
build=$(sed -n 's/.*CURRENT_PROJECT_VERSION: "\(.*\)"/\1/p' project.yml)
./scripts/prepare-duckdb.sh
swift build -c release --product marklook >/dev/null
mkdir -p build/shots docs/screenshots
export AGENT_BROWSER_SESSION=marklook-shots
agent-browser set viewport 1140 780 >/dev/null

# slug | sample | frame mode (ql = Quick Look panel, app = MarkLook app window) | "Open with" label
shots=(
  "jira|ticket.md|ql|Xcode"
  "markdown|notes.md|ql|Xcode"
  "tsv|deploy-log.tsv|ql|Numbers"
  "csv|orders.csv|app|"
  "xlsx|budget.xlsx|app|"
  "json|settings.json|ql|Xcode"
  "jsonl|events.jsonl|ql|Xcode"
  "yaml|deploy.yml|ql|Xcode"
  "sql|schema.sql|ql|Xcode"
  "shell|release.sh|ql|Terminal"
  "tsx|HealthBadge.tsx|ql|Xcode"
  "python|summarize.py|ql|Xcode"
  "diff|cache-layers.diff|ql|Xcode"
  "log|server.log|ql|Console"
  "dockerfile|Dockerfile|ql|Xcode"
  "terraform|main.tf|ql|Xcode"
  "dotenv|.env.example|ql|TextEdit"
)
for entry in "${shots[@]}"; do
  IFS='|' read -r slug sample mode app <<<"$entry"
  html="build/shots/$sample.html"
  .build/release/marklook "docs/samples/$sample" --config docs/samples/config.json \
    --footer "MarkLook Preview, version $version ($build)" -o "$html" 2>/dev/null
  url="file://$root/scripts/shots/frame.html?mode=$mode&app=$app&title=$sample&src=file://$root/$html"
  for theme in light dark; do
    agent-browser set media "$theme" >/dev/null
    agent-browser open "$url" >/dev/null
    sleep 0.6
    agent-browser screenshot "docs/screenshots/$slug-$theme.png" >/dev/null
    echo "docs/screenshots/$slug-$theme.png"
  done
done
agent-browser set viewport 1600 760 >/dev/null
agent-browser set media light >/dev/null
agent-browser open "file://$root/scripts/shots/hero.html" >/dev/null
sleep 0.8
agent-browser screenshot docs/screenshots/hero.png >/dev/null
echo docs/screenshots/hero.png
agent-browser close >/dev/null
