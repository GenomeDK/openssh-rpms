#!/usr/bin/env bash
# Usage: make-repo.sh RPM_DIR OUT_DIR BASE_URL
# Lays the RPMs in RPM_DIR out as a dnf repository under OUT_DIR:
#   elN/ARCH/        binary RPMs + repodata   (baseurl .../el$releasever/$basearch)
#   elN/SRPMS/       source RPMs + repodata
# Requires createrepo_c.
set -euo pipefail
RPM_DIR="${1:?rpm dir}"; OUT="${2:?out dir}"; BASE_URL="${3:?base url}"
BASE_URL="${BASE_URL%/}"
mkdir -p "$OUT"

shopt -s nullglob
for f in "$RPM_DIR"/*.rpm; do
  b="$(basename "$f")"
  case "$b" in *debuginfo*|*debugsource*) continue ;; esac
  el="$(sed -nE 's/.*\.el([0-9]+)(_[0-9]+)?\.[^.]+\.rpm$/\1/p' <<<"$b")"
  arch="$(sed -E 's/.*\.([^.]+)\.rpm$/\1/' <<<"$b")"
  [ -n "$el" ] || { echo "skipping $b (no .elN dist tag)"; continue; }
  [ "$arch" = src ] && arch=SRPMS
  mkdir -p "$OUT/el$el/$arch"
  cp -n "$f" "$OUT/el$el/$arch/"
done

for d in "$OUT"/el*/*/; do
  # gz keeps the metadata readable by the older dnf/libsolv on EL8.
  createrepo_c --quiet --general-compress-type gz "$d"
done

cat > "$OUT/openssh.repo" <<REPO
[openssh-rpm]
name=OpenSSH (latest upstream) for EL\$releasever - \$basearch
baseurl=$BASE_URL/el\$releasever/\$basearch
enabled=1
gpgcheck=0
# Prefer these packages over the distribution's older openssh.
priority=10

[openssh-rpm-source]
name=OpenSSH (latest upstream) for EL\$releasever - Source
baseurl=$BASE_URL/el\$releasever/SRPMS
enabled=0
gpgcheck=0
REPO

cat > "$OUT/index.html" <<HTML
<!doctype html><meta charset="utf-8"><title>OpenSSH RPM repository</title>
<h1>OpenSSH RPM repository</h1>
<p>AlmaLinux / RHEL / Rocky 8, 9, 10 &mdash; x86_64.</p>
<pre>sudo curl -o /etc/yum.repos.d/openssh.repo $BASE_URL/openssh.repo
sudo dnf upgrade openssh openssh-clients openssh-server</pre>
HTML
touch "$OUT/.nojekyll"
