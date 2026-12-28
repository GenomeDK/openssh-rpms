#!/usr/bin/env bash
# Runs INSIDE an AlmaLinux container (see docker-build.sh / the workflow).
# Expects the repo mounted at /work with the verified tarball in /work/sources.
# Env: OPENSSH_VERSION (required). Results land in /work/out.
set -euxo pipefail
: "${OPENSSH_VERSION:?}"
cd /work

# Enable the repos that carry -devel packages (name differs per release).
dnf -y install dnf-plugins-core rpm-build
for r in crb powertools; do dnf config-manager --set-enabled "$r" 2>/dev/null || true; done

DEFS=(--define "openssh_version $OPENSSH_VERSION")
if ! dnf -y builddep "${DEFS[@]}" openssh.spec; then
  echo "builddep failed; retrying without FIDO support (libfido2-devel unavailable?)"
  DEFS+=(--define "_without_fido 1")
  dnf -y builddep "${DEFS[@]}" openssh.spec
fi

TOP=/root/rpmbuild
mkdir -p "$TOP/SOURCES"
cp sources/* "$TOP/SOURCES/"
rpmbuild -ba "${DEFS[@]}" --define "_topdir $TOP" openssh.spec

mkdir -p out
cp "$TOP"/RPMS/*/*.rpm "$TOP"/SRPMS/*.rpm out/

# Smoke test: install what we built and make sure the binaries run.
dnf -y install out/openssh-[0-9]*.$(uname -m).rpm \
               out/openssh-clients-[0-9]*.$(uname -m).rpm \
               out/openssh-server-[0-9]*.$(uname -m).rpm
# Upstream's tarball name and version.h can disagree on the portable suffix
# (openssh-10.7p1.tar.gz reports 10.7p2), so require X.Y to match and only warn
# about the rest.
REPORTED="$(ssh -V 2>&1)"
if [[ "$REPORTED" != "OpenSSH_${OPENSSH_VERSION%p*}p"* ]]; then
  echo "ERROR: built ssh reports '$REPORTED', expected OpenSSH $OPENSSH_VERSION" >&2
  exit 1
fi
if [[ "$REPORTED" != "OpenSSH_${OPENSSH_VERSION}"[,\ ]* ]]; then
  echo "::warning::tarball $OPENSSH_VERSION builds a binary reporting '$REPORTED'"
fi
ssh-keygen -A
/usr/sbin/sshd -t
