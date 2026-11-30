#!/usr/bin/env bash
# Tags a release and pushes it. Usage: ./release.sh 2.4.1
set -euo pipefail

version="${1:?usage: release.sh VERSION}"
branch=$(git rev-parse --abbrev-ref HEAD)

if [ "$branch" != "main" ]; then
  echo "Release from main, not $branch" >&2
  exit 1
fi

for check in lint test build; do
  echo "Running $check"
  npm run "$check" --silent
done

git tag -a "v$version" -m "Release $version"
git push origin "v$version"
echo "Tagged v$version at $(git rev-parse --short HEAD)"
