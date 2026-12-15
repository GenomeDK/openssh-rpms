# OpenSSH RPMs for AlmaLinux / RHEL / Rocky 8, 9 and 10

Up-to-date builds of upstream **OpenSSH (portable)** for Enterprise Linux, published as a
dnf/yum repository and as GitHub release downloads.

> **Disclaimer:** these are unofficial, community-built packages with no support and no warranty.
> They replace the SSH packages from your distribution and are not endorsed by the OpenSSH project,
> AlmaLinux or Red Hat. Use them at your own risk, and test before using them on production systems.

## What you get

- AlmaLinux 8, 9 and 10 (RHEL and Rocky 8, 9, 10 should work too, but only Alma is built and tested)
- Architecture: x86_64 only

Packages: `openssh`, `openssh-clients`, `openssh-server` (plus source RPMs). They use the same names
as the distribution's packages with a higher version, so a normal `dnf upgrade` replaces the stock ones.

## How the packages are built

- A scheduled GitHub Actions workflow checks daily for a new release on the
  [OpenSSH download mirror](https://cdn.openbsd.org/pub/OpenBSD/OpenSSH/portable/).
- The upstream tarball is downloaded and its **PGP signature is verified** against the OpenSSH release key
  (stored in `keys/`). Nothing is patched; the only changes are packaging (systemd unit, PAM file, config includes).
- It is built with `rpmbuild` inside the matching official `almalinux:8/9/10` container.
  Features: PAM, SELinux, Linux audit, Kerberos 5 (GSSAPI authentication), libedit, FIDO2 security keys (when `libfido2-devel` is available).
- The result is installed in the container and smoke-tested (`ssh -V`, `sshd -t`), then published as a GitHub Release
  and added to the yum repository (the last three releases are kept).
- Every run also exposes each RPM as a plain, unzipped workflow artifact.
- The RPMs and repository metadata are **not GPG-signed** (see the notes below).

## Installing

### From the yum repository

```bash
sudo curl -o /etc/yum.repos.d/openssh.repo https://<owner>.github.io/<repo>/openssh.repo
sudo dnf upgrade openssh openssh-clients openssh-server
ssh -V
```

(Replace `<owner>/<repo>` with this repository's GitHub path.)
To go back to the distribution's version: remove the repo file, then
`sudo dnf distro-sync openssh openssh-clients openssh-server`.

### Manually

Download the RPMs for your release (`.el8`, `.el9`, `.el10`) from the
[Releases](../../releases) page and install them with `sudo dnf install ./openssh*.x86_64.rpm`.

## Before you install: things to know

1. **Keep a second way in.** Open a second SSH session (or have console/IPMI/hypervisor access) before
   upgrading `openssh-server`, and verify you can log in with a *new* connection before closing the old ones.
   The upgrade restarts `sshd`; existing sessions survive, new ones may not if something is wrong.
2. **SELinux.** OpenSSH 9.8+ splits `sshd` into `sshd` + `sshd-session` + `sshd-auth`. Older SELinux
   policies (EL8, and EL9 before roughly 9.6) may not know the new helpers, and logins can fail with SELinux
   enforcing. Update `selinux-policy` first and test. Check `ausearch -m avc -ts recent` if logins fail.
3. **System crypto-policies are ignored.** `update-crypto-policies` has no effect on these packages, because the
   policy files use options that only exist in Red Hat's patched OpenSSH. Upstream's secure defaults apply.
   Tune with files in `/etc/ssh/sshd_config.d/` and `/etc/ssh/ssh_config.d/`. This matters if you must meet
   FIPS/DISA-STIG style requirements: **these packages are not suitable for FIPS-mode systems.**
4. **Behaviour changes in new OpenSSH releases.** Newer versions drop old algorithms (e.g. DSA keys, some
   legacy ciphers/MACs) and change defaults (post-quantum key exchange, warnings for non-PQ kex).
   Old clients, appliances and automation may stop connecting. Read the
   [upstream release notes](https://www.openssh.com/releasenotes.html) between your current version and the new one.
5. **Missing Red Hat extras.** No GSSAPI *key exchange* (Red Hat patch), no `openssh-askpass*`,
   `openssh-keycat`, `openssh-ldap`, or `sk-dummy` subpackages. If one of these is installed, dnf may refuse the
   upgrade; `--allowerasing` will remove it.
6. **Config files are kept.** Your existing `/etc/ssh/sshd_config` and `ssh_config` are preserved. Fresh installs
   get an upstream-style config with `UsePAM yes` and `Include` of the `*.d` directories.
   Host keys are untouched; missing ones are generated at service start.
7. **Security updates depend on this project.** Your distro's errata will not patch these packages and dnf
   will prefer this repo while it is enabled. If the build workflow stops (GitHub disables scheduled workflows
   after 60 days of repo inactivity) or the maintainer disappears, you will not receive fixes.
   Subscribe to upstream security announcements yourself.
8. **The packages are not signed.** The repo file sets `gpgcheck=0`, so nothing authenticates the packages beyond
   HTTPS and GitHub's hosting. Anyone who can alter the repository or its Pages site could serve you modified packages.
9. **Verify the build yourself** if you care: the spec, scripts and workflow are all in this repository, and
   `scripts/docker-build.sh 9` rebuilds locally with docker/podman.

## Rolling back

```bash
sudo rm /etc/yum.repos.d/openssh.repo
sudo dnf distro-sync openssh openssh-clients openssh-server
sudo systemctl restart sshd
```
