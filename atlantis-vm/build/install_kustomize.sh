#! /bin/bash

# Install Kustomize
#
# Copyright 2023 Translucent Computing Inc.

set -e
set -u

mkdir -p /build/install_kustomize
cd /build/install_kustomize

KUSTOMIZE_VERSION=$1
ARCH=$2

wget -nv https://github.com/kubernetes-sigs/kustomize/releases/download/kustomize/v${KUSTOMIZE_VERSION}/kustomize_v${KUSTOMIZE_VERSION}_linux_${ARCH}.tar.gz
tar -xzf kustomize_v${KUSTOMIZE_VERSION}_linux_${ARCH}.tar.gz
install -m 0755 kustomize /usr/local/bin/kustomize

rm -rf /build/install_kustomize
