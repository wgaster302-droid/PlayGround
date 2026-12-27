#!/usr/bin/env bash
set -uo pipefail

cd "$(dirname "$0")"

if [[ -z "${CAPTURE_URL:-}" || -z "${CAPTURE_DIR:-}" ]]; then
  echo "Capture defect: CAPTURE_URL and CAPTURE_DIR are required" >&2
  exit 1
fi

mkdir -p "$CAPTURE_DIR" || exit 1

/usr/bin/time -p node "${RUNTIME_DIR:?}/scripts/default-capture.mjs"
status=$?
exit "$status"
