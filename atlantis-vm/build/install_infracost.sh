#! /bin/bash

# This script installs InfraCost.
#
# Copyright 2023 Translucent Computing Inc.

set -e
set -u

mkdir -p /build/install_infracost
cd /build/install_infracost

INFRACOST_VERSION=$1
ARCH=$2

curl -L "https://github.com/infracost/infracost/releases/download/v${INFRACOST_VERSION}/infracost-linux-${ARCH}.tar.gz" > infracost.tar.gz
tar -xzf infracost.tar.gz
install -m 0755 infracost-linux-${ARCH} /usr/local/bin/infracost

rm -rf /build/install_infracost