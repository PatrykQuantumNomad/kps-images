#! /bin/bash

# Install Terraform
#
# Copyright 2023 Translucent Computing Inc.

set -e
set -u

mkdir -p /build/install_terraform
cd /build/install_terraform

TERRAFORM_VERSION=$1
ARCH=$2

if [ `uname -m` = 'x86_64' ]; then 
    ARCH="amd64"
fi

wget -nv "https://releases.hashicorp.com/terraform/${TERRAFORM_VERSION}/terraform_${TERRAFORM_VERSION}_linux_${ARCH}.zip"
unzip -q terraform_${TERRAFORM_VERSION}_linux_${ARCH}.zip
install -o 0 -g 0 -m 0755 terraform /usr/local/bin/terraform

rm -rf /build/install_terraform
