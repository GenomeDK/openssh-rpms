#!/usr/bin/env bash
# Print the newest portable OpenSSH release (e.g. 10.6p2) from the upstream mirror.
set -euo pipefail
BASE_URL="${OPENSSH_BASE_URL:-https://cdn.openbsd.org/pub/OpenBSD/OpenSSH/portable}"
# Releases that are never picked up automatically (space separated).
# 10.7p2: byte-identical to 10.7p1, published under both names by upstream.
IGNORED_VERSIONS="10.7p2"

curl -fsSL --retry 3 "$BASE_URL/" \
  | grep -oE 'openssh-[0-9]+\.[0-9]+p[0-9]+\.tar\.gz' \
  | sed -E 's/^openssh-//; s/\.tar\.gz$//' \
  | grep -vxF -f <(tr ' ' '\n' <<<"$IGNORED_VERSIONS") \
  | sort -uV | tail -n1
