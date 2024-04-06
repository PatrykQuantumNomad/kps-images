# Dockerfile for executing Kubernetes Jobs
#
# Copyright 2023 Translucent Computing Inc.

# Alpine version
ARG ALPINE_VERSION=3.19

# Use the build argument to specify the version of the Atlantis image
FROM alpine:${ALPINE_VERSION}

LABEL maintainer="patryk@translucentcomputing.com"
LABEL version="1.0"
LABEL description="Lightweight Docker image for executing Kubernetes Jobs with bash scripts"

# Install bash, curl, jq, tini and clean up cache
RUN apk update && apk upgrade \
    && apk add --no-cache \
    bash=5.2.21-r0 \
    curl=8.5.0-r0 \
    jq=1.7.1-r0 \
    tini=0.19.0-r2 \
    && rm -rf /var/cache/apk/*

# Specify the Linkerd-await version
ARG LINKERD_AWAIT_VERSION=v0.2.8

# Define an argument for architecture with a default value
ARG ARCH=amd64

# Download the appropriate version of linkerd-await based on architecture
RUN curl -sSLo /usr/local/bin/linkerd-await "https://github.com/linkerd/linkerd-await/releases/download/release%2F${LINKERD_AWAIT_VERSION}/linkerd-await-${LINKERD_AWAIT_VERSION}-${ARCH}" && \
    chmod +x /usr/local/bin/linkerd-await

# Add a user for running Kubernetes jobs
RUN adduser --disabled-password --uid 10000 kubejob

# Copy support utils
COPY utils/ /kubert/utils/
RUN chown -R kubejob:kubejob /kubert

# Switch to non-root user
USER kubejob

# Use tini as entrypoint
ENTRYPOINT ["/sbin/tini", "--"]
