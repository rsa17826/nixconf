#!/usr/bin/env bash
set -euo pipefail

# --- Config ---
ext="${1##*.}"
case "$ext" in
jpg | jpeg) mime="image/jpeg" ;;
png) mime="image/png" ;;
webp) mime="image/webp" ;;
gif) mime="image/gif" ;;
*) mime="image/png" ;;
esac

{
  printf 'data:%s;base64,' "$mime"
  base64 -w0 "$1"
} | wl-copy
