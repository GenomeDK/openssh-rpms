#!/usr/bin/env bash
# Local build: scripts/docker-build.sh EL [VERSION]
#   EL       8, 9 or 10
#   VERSION  upstream version, default: latest
# RPMs end up in ./out. Needs docker (or set ENGINE=podman) and gpg (used to verify the upstream tarball).
set -euo pipefail
EL="${1:?usage: $0 8|9|10 [version]}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
VERSION="${2:-$("$ROOT/scripts/latest-version.sh")}"
"$ROOT/scripts/fetch-source.sh" "$VERSION" "$ROOT/sources"
${ENGINE:-docker} run --rm -v "$ROOT":/work -e OPENSSH_VERSION="$VERSION" \
  "almalinux:$EL" /work/scripts/build-rpm.sh
