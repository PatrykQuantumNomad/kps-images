#! /bin/bash

# Install Terrascan
#
# Copyright 2023 Translucent Computing Inc.

set -e
set -u

if [ `uname -m` = 'x86_64' ]; then 
    ARCH="x86_64"
else 
    ARCH="arm64"
fi;

TERRASCAN_VERSION=$1

mkdir -p /build/install_terrascan
cd /build/install_terrascan

curl -L "https://github.com/tenable/terrascan/releases/download/v${TERRASCAN_VERSION}/terrascan_${TERRASCAN_VERSION}_Linux_${ARCH}.tar.gz" > terrascan.tar.gz
tar -xzf terrascan.tar.gz terrascan
install -m 0755 terrascan /usr/local/bin/terrascan

rm -rf /build/install_terrascan