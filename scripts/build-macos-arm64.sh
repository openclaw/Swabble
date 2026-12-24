#!/usr/bin/env bash
set -euo pipefail
[[ $# == 1 ]] || { echo "Usage: $0 <output-binary>" >&2; exit 2; }
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"
OUTPUT="$1"
mkdir -p "$(dirname "$OUTPUT")"
work="$(mktemp -d "${TMPDIR:-/tmp}/swabble-build.XXXXXX")"
trap 'rm -rf "$work"' EXIT
python3 scripts/release.py plist "$work/Info.plist"
args=(-c release --product swabble --arch arm64 --scratch-path "$ROOT/.build/arm64"
  --jobs 2 --disable-automatic-resolution
  -Xlinker -sectcreate -Xlinker __TEXT -Xlinker __info_plist -Xlinker "$work/Info.plist")
swift build "${args[@]}"
bin_path="$(swift build "${args[@]}" --show-bin-path)"
"$ROOT/scripts/check-macos-artifact.sh" "$bin_path/swabble"
install -m 755 "$bin_path/swabble" "$OUTPUT"
