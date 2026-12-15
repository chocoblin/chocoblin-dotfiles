#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TARGET="gnome-fedora"
STEP=""
EXTRA_ARGS=()

while [[ $# -gt 0 ]]; do
  case "$1" in
    --step1)
      STEP="1-install-prereqs.sh"
      shift
      ;;
    --step2)
      STEP="2-setup-automation.sh"
      shift
      ;;
    --target)
      TARGET="$2"
      shift 2
      ;;
    *)
      EXTRA_ARGS+=("$1")
      shift
      ;;
  esac
done

if [[ -z "$STEP" ]]; then
  echo "Usage: ./install.sh --step1 | --step2 [--target <de-os>] [extra options]"
  echo ""
  echo "Examples:"
  echo "  ./install.sh --step1"
  echo "  ./install.sh --step2"
  echo "  ./install.sh --step2 -y"
  echo ""
  echo "Available targets:"
  find "$REPO_DIR" -mindepth 1 -maxdepth 1 -type d ! -name ".*" -exec basename {} \;
  exit 1
fi

SCRIPT_PATH="$REPO_DIR/$TARGET/$STEP"

if [[ -f "$SCRIPT_PATH" ]]; then
  exec "$SCRIPT_PATH" "${EXTRA_ARGS[@]}"
else
  echo "Error: Could not find $SCRIPT_PATH"
  exit 1
fi
