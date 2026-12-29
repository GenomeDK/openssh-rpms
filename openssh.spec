# OpenSSH (portable) for AlmaLinux / RHEL / Rocky 8, 9 and 10.
#
# The upstream version is injected by the build scripts with
#   --define 'openssh_version X.YpZ'
# The default below is only used for manual builds.
%{!?openssh_version:%global openssh_version 10.6p2}

# Bump this when the packaging changes but the upstream version does not.
%global spec_release 1

%global sshd_uid 74
%global sshd_gid 74

# Built-in FIDO/U2F security key support (needs libfido2-devel).
# Disable with: rpmbuild --without fido
%bcond_without fido

Name:           openssh
Version:        %{openssh_version}
Release:        %{spec_release}%{?dist}
Summary:        The OpenSSH implementation of SSH protocol 2
License:        BSD-3-Clause AND BSD-2-Clause AND ISC AND SSH-OpenSSH AND ssh-keyscan AND sprintf AND LicenseRef-Fedora-Public-Domain AND X11-distribute-modifications-variant
URL:            https://www.openssh.com/portable.html
Source0:        https://cdn.openbsd.org/pub/OpenBSD/OpenSSH/portable/openssh-%{version}.tar.gz
Source1:        sshd.pam
Source2:        sshd.service
Source3:        sshd.sysconfig

BuildRequires:  gcc
BuildRequires:  make
BuildRequires:  openssl-devel >= 1.1.1
BuildRequires:  pam-devel
BuildRequires:  zlib-devel
BuildRequires:  libselinux-devel
BuildRequires:  audit-libs-devel
BuildRequires:  krb5-devel
BuildRequires:  libedit-devel
BuildRequires:  ncurses-devel
BuildRequires:  systemd-rpm-macros
%if %{with fido}
BuildRequires:  libfido2-devel
%endif

# Drop-in replacement for the distribution packages (same names, newer version).
Obsoletes:      openssh-keysign < %{version}-%{release}
Provides:       openssh-keysign = %{version}-%{release}

%description
SSH (Secure SHell) is a program for logging into and executing commands on a
remote machine. OpenSSH is OpenBSD's implementation of the SSH protocol.

This package contains the files shared by the client and the server
(ssh-keygen, ssh-keysign and the moduli file). Install openssh-clients,
openssh-server or both.

%package clients
Summary:        OpenSSH client applications
Requires:       openssh%{?_isa} = %{version}-%{release}

%description clients
The OpenSSH client applications: ssh, scp, sftp, ssh-add, ssh-agent,
ssh-keyscan and ssh-copy-id.

%package server
Summary:        The OpenSSH server daemon
Requires:       openssh%{?_isa} = %{version}-%{release}
Requires:       pam
Requires(pre):  shadow-utils
%{?systemd_requires}

%description server
The OpenSSH server daemon (sshd) and the sftp server.

%prep
# The top-level directory inside upstream's tarball does not always match the
# file name (openssh-10.7p2.tar.gz unpacks to openssh-10.7p1/), so strip it.
%setup -q -c -T
tar -xzf %{SOURCE0} --strip-components=1

%build
%configure \
    --sysconfdir=%{_sysconfdir}/ssh \
    --libexecdir=%{_libexecdir}/openssh \
    --datadir=%{_datadir}/openssh \
    --with-default-path=/usr/local/bin:/usr/bin \
    --with-superuser-path=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin \
    --with-privsep-path=%{_datadir}/empty.sshd \
    --with-privsep-user=sshd \
    --with-sandbox=seccomp_filter \
    --with-pam \
    --with-selinux \
    --with-audit=linux \
    --with-kerberos5 \
    --with-libedit \
%if %{with fido}
    --with-security-key-builtin \
%endif
    --with-mantype=man \
    --with-ipaddr-display \
    --with-pie \
    --without-zlib-version-check \
    --disable-strip
%make_build

%install
make install-nokeys DESTDIR=%{buildroot}

install -d %{buildroot}%{_sysconfdir}/ssh/ssh_config.d
install -d %{buildroot}%{_sysconfdir}/ssh/sshd_config.d
install -d -m 0711 %{buildroot}%{_datadir}/empty.sshd
install -D -m 0644 %{SOURCE1} %{buildroot}%{_sysconfdir}/pam.d/sshd
install -D -m 0644 %{SOURCE2} %{buildroot}%{_unitdir}/sshd.service
install -D -m 0640 %{SOURCE3} %{buildroot}%{_sysconfdir}/sysconfig/sshd
install -m 0755 contrib/ssh-copy-id %{buildroot}%{_bindir}/ssh-copy-id
install -D -m 0644 contrib/ssh-copy-id.1 %{buildroot}%{_mandir}/man1/ssh-copy-id.1

# Config defaults: enable PAM and drop-in directories. Include must come first
# because the first value seen for an option wins.
sed -i '1i Include /etc/ssh/sshd_config.d/*.conf\n' %{buildroot}%{_sysconfdir}/ssh/sshd_config
echo 'UsePAM yes' >> %{buildroot}%{_sysconfdir}/ssh/sshd_config
sed -i '1i Include /etc/ssh/ssh_config.d/*.conf\n' %{buildroot}%{_sysconfdir}/ssh/ssh_config
grep -q '%{_libexecdir}/openssh/sftp-server' %{buildroot}%{_sysconfdir}/ssh/sshd_config

%pre server
getent group sshd >/dev/null || groupadd -r -g %{sshd_gid} sshd
getent passwd sshd >/dev/null || \
    useradd -r -u %{sshd_uid} -g sshd -d %{_datadir}/empty.sshd -s /sbin/nologin \
            -c "Privilege-separated SSH" sshd
exit 0

%post server
%systemd_post sshd.service

%preun server
%systemd_preun sshd.service

%postun server
%systemd_postun_with_restart sshd.service

%files
%license LICENCE
%doc README.md ChangeLog OVERVIEW PROTOCOL* README.dns README.privsep
%dir %{_sysconfdir}/ssh
%attr(0644,root,root) %config(noreplace) %{_sysconfdir}/ssh/moduli
%{_bindir}/ssh-keygen
%dir %{_libexecdir}/openssh
%attr(4711,root,root) %{_libexecdir}/openssh/ssh-keysign
%{_mandir}/man1/ssh-keygen.1*
%{_mandir}/man5/moduli.5*
%{_mandir}/man8/ssh-keysign.8*

%files clients
%config(noreplace) %{_sysconfdir}/ssh/ssh_config
%dir %{_sysconfdir}/ssh/ssh_config.d
%{_bindir}/ssh
%{_bindir}/scp
%{_bindir}/sftp
%{_bindir}/ssh-add
%{_bindir}/ssh-agent
%{_bindir}/ssh-keyscan
%{_bindir}/ssh-copy-id
%{_libexecdir}/openssh/ssh-pkcs11-helper
%{_libexecdir}/openssh/ssh-sk-helper
%{_mandir}/man1/ssh.1*
%{_mandir}/man1/scp.1*
%{_mandir}/man1/sftp.1*
%{_mandir}/man1/ssh-add.1*
%{_mandir}/man1/ssh-agent.1*
%{_mandir}/man1/ssh-keyscan.1*
%{_mandir}/man1/ssh-copy-id.1*
%{_mandir}/man5/ssh_config.5*
%{_mandir}/man8/ssh-pkcs11-helper.8*
%{_mandir}/man8/ssh-sk-helper.8*

%files server
%config(noreplace) %{_sysconfdir}/ssh/sshd_config
%dir %attr(0700,root,root) %{_sysconfdir}/ssh/sshd_config.d
%config(noreplace) %{_sysconfdir}/pam.d/sshd
%config(noreplace) %attr(0640,root,root) %{_sysconfdir}/sysconfig/sshd
%{_unitdir}/sshd.service
%{_sbindir}/sshd
%{_libexecdir}/openssh/sshd-session
%{_libexecdir}/openssh/sshd-auth
%{_libexecdir}/openssh/sftp-server
%dir %attr(0711,root,root) %{_datadir}/empty.sshd
%{_mandir}/man5/sshd_config.5*
%{_mandir}/man8/sshd.8*
%{_mandir}/man8/sftp-server.8*

%changelog
* Tue Dec 15 2026 Packager <packager@example.com> - 10.6p2-1
- Initial packaging of upstream OpenSSH portable for EL8/9/10
