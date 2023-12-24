#! /bin/bash

# This script installs kubectl.
#
# Copyright 2023 Translucent Computing Inc.


set -e
set -u

mkdir -p /build/install_kubectl
cd /build/install_kubectl

KUBECTL_VERSION=$1
ARCH=$2

wget -nv "https://storage.googleapis.com/kubernetes-release/release/v${KUBECTL_VERSION}/bin/linux/${ARCH}/kubectl"
install -m 0755 kubectl /usr/local/bin/kubectl

rm -rf /build/install_kubectl
