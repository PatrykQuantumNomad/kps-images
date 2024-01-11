# Dockerfile for Atlantis with Enhanced Security and Performance
#
# Copyright 2023 Translucent Computing Inc.

# Atlantis version
ARG ATLANTIS_VERSION=v0.27.0-debian

# Use the build argument to specify the version of the Atlantis image
FROM ghcr.io/runatlantis/atlantis:${ATLANTIS_VERSION}

ARG TARGETARCH

# Cloud Tools version
ARG CLOUD_SDK_VERSION=458.0.1
ARG KUBECTL_VERSION=1.26.12
ARG KUSTOMIZE_VERSION=5.3.0
ARG HELM_VERSION=3.13.3

# Terrafrom Tools version
ARG TERRAFORM_VERSION=1.6.6
ENV DEFAULT_TERRASCAN_VERSION=${TERRAFORM_VERSION}
ARG TERRAGRUNT_VERSION=0.54.12
ARG TERRASCAN_VERSION=1.18.11
ARG INFRACOST_VERSION=0.10.31

USER root

# Install required packages
RUN apt-get update -qqy && apt-get -qqy upgrade && apt-get install -qqy \
    lsb-release=12.0-1 \
    bash=5.2.15-2+b2 \
    bash-completion=1:2.11-6 \
    jq=1.6-2.1 \
    python3-full \
    python3-pip \
    nano=7.2-1 \
    wget \
    bc && \
    apt-get clean && \
    rm -rf /var/lib/apt/lists/*

# Add all build files
COPY ./build /build

# Add cloud sdk first, gsutil required by some installers
ENV PATH /usr/local/google-cloud-sdk/bin:$PATH
RUN /build/install_cloud_sdk.sh ${CLOUD_SDK_VERSION}

# Install other tools
RUN /build/install_kubectl.sh ${KUBECTL_VERSION} ${TARGETARCH} && \
    /build/install_kustomize.sh ${KUSTOMIZE_VERSION} ${TARGETARCH} && \
    /build/install_helm.sh ${HELM_VERSION} && \
    /build/install_terraform.sh ${TERRAFORM_VERSION} ${TARGETARCH} && \
    /build/install_terragrunt.sh ${TERRAGRUNT_VERSION} ${TARGETARCH} && \
    /build/install_tfsec.sh && \
    /build/install_terrascan.sh ${TERRASCAN_VERSION} && \
    /build/install_infracost.sh ${INFRACOST_VERSION} ${TARGETARCH}

# Read UID and GID from environment variables
# Provide default values if they are not set
ARG ATLANTIS_UID=10000
ENV ATLANTIS_UID=${ATLANTIS_UID}
ARG ATLANTIS_GID=10000
ENV ATLANTIS_GID=${ATLANTIS_GID}

# Update UID and GID of atlantis user
RUN usermod -u $ATLANTIS_UID -s /bin/bash atlantis && groupmod -g $ATLANTIS_GID atlantis

# Switch user
USER atlantis

# Set env var for atlantis user
ENV PATH /usr/local/google-cloud-sdk/bin:$PATH
ENV TERM xterm

RUN gcloud --version && \
    kubectl version --client && \
    helm version && \
    kustomize version && \
    CHECKPOINT_DISABLE=true terraform version && \
    terragrunt -version && \
    terrascan version && \
    tfsec --version && \
    infracost --version

# gcloud scripts
COPY ./scripts/gcloud_setup.sh /usr/local/bin/gcloud_setup.sh

# Support functions
COPY ./scripts/support.sh /kubert/scripts/support.sh
COPY ./scripts/infracost.sh /kubert/scripts/infracost.sh
COPY ./scripts/terrascan.sh /kubert/scripts/terrascan.sh
COPY ./scripts/retrieve_vault_env_var.sh /kubert/scripts/retrieve_vault_env_var.sh
RUN chown -R ${ATLANTIS_UID}:${ATLANTIS_GID} /kubert

# Copy the custom entrypoint script
COPY ./scripts/custom-entrypoint.sh /usr/local/bin/custom-entrypoint.sh

RUN terrascan init

# Set the custom entrypoint script
ENTRYPOINT ["custom-entrypoint.sh"]
