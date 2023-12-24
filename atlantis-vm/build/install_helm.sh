#! /bin/bash

# Install Helm
#
# Copyright 2023 Translucent Computing Inc.

set -e
set -u

mkdir -p /build/install_helm
cd /build/install_helm

HELM_VERSION=$1

curl -fsSL -o get_helm.sh https://raw.githubusercontent.com/helm/helm/v${HELM_VERSION}/scripts/get-helm-3
chmod +x get_helm.sh
./get_helm.sh

rm -rf /build/install_helm
