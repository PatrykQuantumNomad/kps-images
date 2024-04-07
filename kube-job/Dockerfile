# Dockerfile for Kubernetes Job Execution with Linkerd-await Integration
#
# This Docker image is designed to run Kubernetes jobs with the inclusion of the linkerd-await tool. 
# The linkerd-await utility ensures graceful shutdown of the Linkerd proxy sidecar in Kubernetes jobs, 
# allowing for clean and orderly termination of pods. This image is built on Debian and includes essential 
# tools like bash, curl, jq, and tini, providing a lightweight yet powerful environment for running scripts 
# and tasks within a Kubernetes cluster. The setup involves careful selection of package versions and system 
# configuration to run as a non-root user, enhancing security and reducing potential attack surfaces.
#
# Copyright 2023 Translucent Computing Inc.

ARG DEBIAN_TAG=bookworm-20240311

FROM debian:${DEBIAN_TAG}

LABEL maintainer="patryk@translucentcomputing.com" \
      version="1.0" \
      description="Lightweight Docker image for executing Kubernetes Jobs with bash scripts."

# Install bash, curl, jq, tini, and clean up cache
RUN apt-get update && \
    apt-get install -y --no-install-recommends \
    ca-certificates \
    bash=5.2.15-2+b2 \
    curl=7.88.1-10+deb12u5 \
    jq=1.6-2.1 \
    tini=0.19.0-1 && \
    apt-get clean && \
    rm -rf /var/lib/apt/lists/*

# Specify the Linkerd-await version
ARG LINKERD_AWAIT_VERSION=v0.2.8

# Define an argument for architecture with a default value
ARG ARCH=amd64

# Add a user for running Kubernetes jobs
RUN adduser --disabled-password --gecos '' --uid 10000 kubejob

# Copy support utils
COPY utils/ /kubert/utils/

# Copy the startup script
COPY start.sh /kubert/start.sh

# Download the appropriate version of linkerd-await based on architecture
RUN curl -sSLo /kubert/linkerd-await "https://github.com/linkerd/linkerd-await/releases/download/release%2F${LINKERD_AWAIT_VERSION}/linkerd-await-${LINKERD_AWAIT_VERSION}-${ARCH}" && \
    chmod 755 /kubert/linkerd-await && \
    chmod +x /kubert/start.sh && \
    chown -R kubejob:kubejob /kubert

# Switch to non-root user
USER kubejob

# Use tini and start.sh as entrypoint
ENTRYPOINT ["/usr/bin/tini", "--", "/kubert/start.sh"]
