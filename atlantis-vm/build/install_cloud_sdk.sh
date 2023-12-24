#! /bin/bash

# Install Google Cloud SDK, gcloud
#
# Copyright 2023 Translucent Computing Inc.

set -e
set -u

CLOUD_SDK_VERSION=$1

if [ `uname -m` = 'x86_64' ]; then 
    ARCH="x86_64"
else 
    ARCH="arm"
fi;

cd /build

wget -nv "https://dl.google.com/dl/cloudsdk/channels/rapid/downloads/google-cloud-sdk-${CLOUD_SDK_VERSION}-linux-${ARCH}.tar.gz"
tar -C /usr/local -xzf "google-cloud-sdk-${CLOUD_SDK_VERSION}-linux-${ARCH}.tar.gz"
rm "google-cloud-sdk-${CLOUD_SDK_VERSION}-linux-${ARCH}.tar.gz"

gcloud config set core/disable_usage_reporting true
gcloud config set component_manager/disable_update_check true
gcloud config set survey/disable_prompts true
gcloud config set enable_feature_flags false
gcloud components install alpha beta terraform-tools gke-gcloud-auth-plugin --quiet

rm -rf /usr/local/google-cloud-sdk/.install/.backup

gcloud --version
gsutil version -l
