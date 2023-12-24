#! /bin/bash

# Install TfSec
# Running latest version since issues with script when using versions.
#
# Copyright 2023 Translucent Computing Inc.

set -e
set -u

mkdir -p /build/install_tfsec
cd /build/install_tfsec

curl -s https://raw.githubusercontent.com/aquasecurity/tfsec/master/scripts/install_linux.sh | bash

rm -rf /build/install_tfsec