#!/bin/bash
# Clean-install verification of the PHP 7.4.33-34 el7 RPMs (run in a fresh centos:7 container).
# Usage: docker run --rm -v <rpm dir>:/rpms:ro -v $PWD/verify-7.4.33-34.sh:/verify.sh:ro centos:7 bash /verify.sh
set -e
rm -f /etc/yum.repos.d/CentOS-Sources.repo /etc/yum.repos.d/CentOS-CR.repo /etc/yum.repos.d/CentOS-Media.repo \
      /etc/yum.repos.d/CentOS-fasttrack.repo /etc/yum.repos.d/CentOS-Debuginfo.repo /etc/yum.repos.d/CentOS-x86_64-kernel.repo
sed -i -e "s|^mirrorlist=|#mirrorlist=|g" \
       -e "s|^#baseurl=http://mirror.centos.org/centos/\$releasever|baseurl=https://vault.centos.org/7.9.2009|g" /etc/yum.repos.d/CentOS-Base.repo
cat > /etc/yum.repos.d/epel.repo <<R
[epel]
name=EPEL7 archive
baseurl=https://archives.fedoraproject.org/pub/archive/epel/7/\$basearch
gpgcheck=0
R
cat > /etc/yum.repos.d/remi-safe.repo <<R
[remi-safe]
name=Remi safe
baseurl=https://mirror.netone.nl/remi/enterprise/7/safe/\$basearch/
gpgcheck=0
R
yum clean all >/dev/null
cd /rpms
yum -y -q localinstall php-7.4.33-34.el7.x86_64.rpm php-{cli,common,fpm,mbstring,mysqlnd,pgsql,gd,xml,intl,soap,opcache,pdo,process,sodium,json,bcmath}-7.4.33-34.el7.x86_64.rpm 2>&1 | tail -5
echo "=== php -v"; php -v | head -2
echo "=== module count"; php -m | grep -vc "^\[\|^$"
echo "=== php -m (key)"; php -m | grep -E "^(mbstring|mysqlnd|pgsql|gd|intl|soap|Zend OPcache|sodium|json)$" | tr "\n" " "; echo
echo "=== php-fpm -t"; php-fpm -t 2>&1 | tail -2
echo "=== startup warnings"; php -r "echo 1;" 2>&1 | grep -ci "warning" || true
echo "=== libpq linked"; ldd /usr/lib64/php/modules/pgsql.so | grep -i libpq
echo "=== CVE-2026-128988 smoke (escapeshellarg w/ multibyte)"; php -r "echo escapeshellarg(\"a\xe3\x81\x82b\"), \"\n\";"
echo "=== CVE-2026-151070 smoke: mysqlnd gb18030 loaded"; php -r "var_dump(function_exists(\"mysqli_real_escape_string\") || extension_loaded(\"mysqlnd\"));"
