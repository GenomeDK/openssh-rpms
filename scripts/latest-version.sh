#!/usr/bin/env bash
# Print the newest portable OpenSSH release (e.g. 10.6p2) from the upstream mirror.
set -euo pipefail
BASE_URL="${OPENSSH_BASE_URL:-https://cdn.openbsd.org/pub/OpenBSD/OpenSSH/portable}"
curl -fsSL --retry 3 "$BASE_URL/" \
  | grep -oE 'openssh-[0-9]+\.[0-9]+p[0-9]+\.tar\.gz' \
  | sed -E 's/^openssh-//; s/\.tar\.gz$//' \
  | sort -uV | tail -n1
