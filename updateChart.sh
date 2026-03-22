#!/usr/bin/env bash
set -euo pipefail

CHART_FILE="Chart.yaml"
REPO_URL="https://byrdarov.github.io/base-helm"

if [[ ! -f "$CHART_FILE" ]]; then
  echo "Chart.yaml not found in current directory"
  exit 1
fi

current_version="$(grep '^version:' "$CHART_FILE" | awk '{print $2}')"

if [[ -z "${current_version:-}" ]]; then
  echo "Could not read version from Chart.yaml"
  exit 1
fi

IFS='.' read -r major minor patch <<< "$current_version"

if [[ -z "${major:-}" || -z "${minor:-}" || -z "${patch:-}" ]]; then
  echo "Version '$current_version' is not in x.y.z format"
  exit 1
fi

new_version="${major}.${minor}.$((patch + 1))"

echo "Bumping chart version: $current_version -> $new_version"

tmp_file="$(mktemp)"
awk -v new_version="$new_version" '
  /^version:/ { print "version: " new_version; next }
  { print }
' "$CHART_FILE" > "$tmp_file"
mv "$tmp_file" "$CHART_FILE"

echo "Packaging chart..."
helm package .

echo "Updating repo index..."
helm repo index . --url "$REPO_URL"

echo "Git status:"
git status --short

echo "Committing release..."
git add Chart.yaml index.yaml ./*.tgz
git commit -m "release: base-helm ${new_version}"

echo "Pushing..."
git push

echo "Done. Released version ${new_version}"