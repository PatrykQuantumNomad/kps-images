# Atlantis Docker Setup with Enhanced Security

This repository contains the Dockerfile and a scripts used to set up
Atlantis with enhanced security and performance features.
The Dockerfile is configured to build an Atlantis environment with additional
cloud and Terraform tools, while the secrets.sh script is designed to securely
import environment variables from Google Secret Manager.

## Dockerfile

- Atlantis Version: The Dockerfile uses ghcr.io/runatlantis/atlantis:${ATLANTIS_VERSION} as the base image, allowing for a specific version of Atlantis to be specified via build arguments.
- Cloud and Terraform Tools: The Dockerfile includes a suite of tools for cloud management and Terraform operations, such as Google Cloud SDK, kubectl, kustomize, helm, terragrunt, terrascan, and infracost.
- Security Enhancements: All tools are installed securely, with version control for each tool to ensure compatibility and stability.
- Performance Optimization: The Dockerfile is optimized for performance, reducing build times and ensuring efficient operation of the Atlantis server.

## Scripts

The parent entry point scripts have been overwritten.
The custom entry point scripts configures gcloud service account login,
and imports environment variables from Google Secret Manager.

## Build

For local testing use the Makefile to build multi-architecture image.

```bash
make build_atlantis_image
```

The is project was designed to be build by Google Cloud Build.
The cloudbuild.yaml file is set up to automate the process of building, scanning,
and deploying a multi-architecture Docker image using Google Cloud Build.
