# Dockerfile for building a Docker image that includes gcloud, Helm, and GKE gcloud auth plugin.
# This image can be used for CI/CD pipelines to interact with Google Kubernetes Engine (GKE) clusters.

# Use gcloud image as the base image
FROM gcr.io/cloud-builders/gcloud

# Define an argument for the Helm version to install
ARG HELM_VERSION=v3.12.0

# Set environment variables
ENV HELM_VERSION=$HELM_VERSION
ENV USE_GKE_GCLOUD_AUTH_PLUGIN=True

# Copy the custom helm.bash script into the image
COPY helm.bash /builder/helm.bash

# Ensure the script is executable and prepare the environment for Helm installation
RUN chmod +x /builder/helm.bash && \
  mkdir -p /builder/helm && \
  apt-get update && \
  apt-get install -y --no-install-recommends curl && \
  curl -SL https://get.helm.sh/helm-${HELM_VERSION}-linux-amd64.tar.gz -o helm.tar.gz && \
  tar zxvf helm.tar.gz --strip-components=1 -C /builder/helm linux-amd64 && \
  rm helm.tar.gz && \
  # Clean up unnecessary files to reduce image size
  apt-get --purge -y autoremove && \
  apt-get clean && \
  rm -rf /var/lib/apt/lists/*

# Install the GKE gcloud auth plugin
RUN gcloud -q components install gke-gcloud-auth-plugin

# Add Helm binary directory to the PATH
ENV PATH=/builder/helm/:$PATH

# Set the entrypoint to the custom helm.bash script
ENTRYPOINT ["/builder/helm.bash"]
