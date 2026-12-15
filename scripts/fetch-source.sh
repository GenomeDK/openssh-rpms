#!/usr/bin/env bash
# Usage: fetch-source.sh VERSION DEST_DIR
# Downloads openssh-VERSION.tar.gz and its signature from upstream and verifies
# it against the release key committed in keys/openssh-release.asc.
set -euo pipefail
VERSION="${1:?version}"; DEST="${2:?dest dir}"
BASE_URL="${OPENSSH_BASE_URL:-https://cdn.openbsd.org/pub/OpenBSD/OpenSSH/portable}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TARBALL="openssh-$VERSION.tar.gz"

mkdir -p "$DEST"
curl -fsSL --retry 3 -o "$DEST/$TARBALL"     "$BASE_URL/$TARBALL"
curl -fsSL --retry 3 -o "$DEST/$TARBALL.asc" "$BASE_URL/$TARBALL.asc"

KEYRING="$(mktemp)"; trap 'rm -f "$KEYRING"' EXIT
gpg --dearmor < "$ROOT/keys/openssh-release.asc" > "$KEYRING"
if gpgv --keyring "$KEYRING" "$DEST/$TARBALL.asc" "$DEST/$TARBALL"; then
  echo "Signature OK for $TARBALL"
else
  echo "ERROR: signature verification failed for $TARBALL" >&2
  echo "If upstream rotated its release key, refresh keys/openssh-release.asc" >&2
  echo "from https://cdn.openbsd.org/pub/OpenBSD/OpenSSH/RELEASE_KEY.asc after verifying it." >&2
  exit 1
fi
