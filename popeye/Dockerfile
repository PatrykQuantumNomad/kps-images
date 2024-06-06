# ---------------------------------------------------------------
# Dockerfile for Custom Popeye Image with linkerd-await
# Maintainer: Patryk (patryk@translucentcomputing.com)
# Base Image: derailed/popeye:v0.20.2
# Description: This Dockerfile extends the Popeye image by 
#              installing curl and downloading the appropriate
#              version of linkerd-await based on the architecture.
# ---------------------------------------------------------------

# Use the Popeye base image
FROM derailed/popeye:v0.20.2

# Set the maintainer label
LABEL maintainer="patryk@translucentcomputing.com"

# Define environment variables for linkerd-await version and architecture
ENV LINKERD_AWAIT_VERSION=v0.2.9
ENV ARCH=amd64

# Switch to root user to perform installation tasks
USER root

# Create the directory for linkerd-await, install curl, 
# download linkerd-await, set permissions, clean up cache, 
# and remove curl for security reasons
RUN mkdir -p /kubert && \
    apk add --update curl libc6-compat libgcc && \
    curl -sSLo /kubert/linkerd-await "https://github.com/linkerd/linkerd-await/releases/download/release%2F${LINKERD_AWAIT_VERSION}/linkerd-await-${LINKERD_AWAIT_VERSION}-${ARCH}" && \
    chmod 755 /kubert/linkerd-await && \
    chown -R 5000 /kubert && \
    apk del curl && \
    rm -rf /var/cache/apk/*

# Switch to a non-root user for better security
USER 5000

ENTRYPOINT [ "/kubert/linkerd-await", "--shutdown", "--", "/bin/popeye" ]