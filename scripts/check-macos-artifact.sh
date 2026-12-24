#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 1 ]]; then
  echo "Usage: $0 <swabble-binary-or-zip>" >&2
  exit 1
fi

ARTIFACT="$1"
TMP_DIR="$(mktemp -d "${TMPDIR:-/tmp}/swabble-artifact.XXXXXX")"
cleanup() {
  rm -rf "$TMP_DIR"
}
trap cleanup EXIT

if [[ "$ARTIFACT" == *.zip ]]; then
  unzip -q "$ARTIFACT" -d "$TMP_DIR"
  BINARY="$TMP_DIR/swabble"
else
  BINARY="$ARTIFACT"
fi

if [[ ! -f "$BINARY" ]]; then
  echo "Expected swabble binary not found in artifact: $ARTIFACT" >&2
  exit 1
fi

architectures="$(lipo -archs "$BINARY")"
if [[ "$architectures" != arm64 ]]; then
  echo "Expected arm64 only, found $architectures" >&2
  exit 1
fi
file "$BINARY"
