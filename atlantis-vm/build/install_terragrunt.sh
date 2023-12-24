#! /bin/bash

# Install Terragrunt
#
# Copyright 2023 Translucent Computing Inc.

set -e
set -u

mkdir -p /build/install_terragrunt
cd /build/install_terragrunt

TERRAGRUNT_VERSION=$1
ARCH=$2

wget -nv "https://github.com/gruntwork-io/terragrunt/releases/download/v${TERRAGRUNT_VERSION}/terragrunt_linux_${ARCH}"
install -m 0755 terragrunt_linux_${ARCH} /usr/local/bin/terragrunt

rm -rf /build/install_terragrunt

