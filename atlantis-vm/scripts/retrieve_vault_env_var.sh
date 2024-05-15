#!/bin/sh

# This script sets up the environment for Terraform with Vault. It retrieves secrets from Google Cloud Secret Manager
# and Kubernetes TLS certificates to configure the Vault provider in Terraform.
#
# Arguments:
#   CLUSTER_NAME - Name of the GKE cluster.
#   LOCATION - Location of the GKE cluster (zone or region).
#   PROJECT_ID - Google Cloud project ID.
#   VAULT_TLS_NAMESPACE - Kubernetes namespace of the Vault TLS secret.
#   VAULT_TLS_SECRET_NAME - Name of the Vault TLS secret in Kubernetes.
#
# Dependencies:
#   - Google Cloud SDK and kubectl must be installed and configured.
#   - jq tool for parsing JSON data.
#
# Copyright 2024 Translucent Computing Inc.

set -eu # Exit immediately if a command exits with a non-zero status or an undefined variable is used.

# Validate script arguments
if [ $# -ne 5 ]; then
    echo "Error: Invalid number of arguments."
    echo "Usage: $0 <CLUSTER_NAME> <LOCATION> <PROJECT_ID> <VAULT_TLS_NAMESPACE> <VAULT_TLS_SECRET_NAME>"
    exit 1
fi

# Read arguments
CLUSTER_NAME=$1
LOCATION=$2
PROJECT_ID=$3
VAULT_TLS_NAMESPACE=$4
VAULT_TLS_SECRET_NAME=$5

# Files
VAULT_TLS_DIR="/home/atlantis/vault-tls"
TMPDIR="/tmp/kubectl_$(tr -dc A-Za-z0-9 </dev/urandom | head -c 13)"
KUBECONFIG_PATH="${TMPDIR}/config"

# Import the functions
. /kubert/utils/sh/secret_retrieval_support.sh

# Initialize environment file
: > "$ENV_VAULT_FILE"

# Fetch each secret from Google Cloud Secret Manager, export it, and write to the env file
log_message "Fetching and exporting Terrafrom Vault user credentidal from GCP Secret Manager"
fetch_and_export_secret "tc-tekstack-kps-prod-tf-user-sm" "latest" "TERRAFORM_VAULT_USERNAME" true "$ENV_VAULT_FILE"
fetch_and_export_secret "tc-tekstack-kps-prod-tf-password-sm" "latest" "TERRAFORM_VAULT_PASSWORD" true "$ENV_VAULT_FILE"

# Setup temporary kubectl config
mkdir -p "${TMPDIR}"
trap 'rm -rf "${TMPDIR}"' EXIT

export KUBECONFIG="${KUBECONFIG_PATH}"

# Fetch GKE cluster credentials and set up Kubernetes contexts
log_message "Fetching and exporting GKE Kubernetes credentials."
fetch_gke_cluster_credentials "$CLUSTER_NAME" "$LOCATION" "$PROJECT_ID"

# Fetch and save the required Kubernetes secret
log_message "Fetching and stroing Kubernetes Vault secret."
fetch_and_save_k8s_secret "$VAULT_TLS_SECRET_NAME" "$VAULT_TLS_NAMESPACE" "$VAULT_TLS_DIR"

# Append TLS cert details to the environment file in CSV format
printf ",VAULT_CACERT=%s/ca.crt,VAULT_CLIENT_CERT=%s/tls.crt,VAULT_CLIENT_KEY=%s/tls.key" "$VAULT_TLS_DIR" "$VAULT_TLS_DIR" "$VAULT_TLS_DIR" >> "$ENV_VAULT_FILE"