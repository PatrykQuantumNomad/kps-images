#!/usr/bin/env bash

# -----------------------------------------------------------------------------
# Script Name:  helm_cloud_builder.sh
# Description:  This script sets up the necessary environment for Helm operations,
#               including Kubernetes cluster configuration, SSH tunnel setup, and
#               Helm plugin installation. It is intended to be used in a CI/CD pipeline.
#
# Copyright 2024 Translucent Computing Inc.
# -----------------------------------------------------------------------------

# Bash safeties: exit on error, no unset variables, pipelines can't hide errors
set -o errexit -o nounset -o pipefail

# Function to display usage instructions for environment variables
function display_usage_instructions() {
    cat <<EOF
No cluster is set. To set the cluster (and the region/zone where it is found), set the environment variables:
  CLOUDSDK_COMPUTE_REGION=<cluster region> (for regional clusters)
  CLOUDSDK_COMPUTE_ZONE=<cluster zone> (for zonal clusters)
  CLOUDSDK_CONTAINER_CLUSTER=<cluster name>
  USE_INTERNAL_IP=<true|false> (optional, default is false)
EOF
    exit 1
}

# Function to get cluster credentials
function get_cluster_credentials() {
    local project=${GCLOUD_PROJECT:-$(gcloud config get-value core/project 2> /dev/null)}
    local cluster=${CLOUDSDK_CONTAINER_CLUSTER:-$(gcloud config get-value container/cluster 2> /dev/null)}
    local region=${CLOUDSDK_COMPUTE_REGION:-$(gcloud config get-value compute/region 2> /dev/null)}
    local zone=${CLOUDSDK_COMPUTE_ZONE:-$(gcloud config get-value compute/zone 2> /dev/null)}
    local internal_ip=${USE_INTERNAL_IP:-false}

    [[ -z "$cluster" ]] && display_usage_instructions
    [[ -z "$zone" && -z "$region" ]] && display_usage_instructions

    local get_credentials_command="gcloud container clusters get-credentials --project ${project}"

    if [[ "$internal_ip" = true ]]; then
        get_credentials_command="$get_credentials_command --internal-ip"
    fi

    if [[ -n "$region" ]]; then
        echo "Running: $get_credentials_command --region ${region} ${cluster}"
        $get_credentials_command --region "${region}" "${cluster}"
    else
        echo "Running: $get_credentials_command --zone ${zone} ${cluster}"
        $get_credentials_command --zone "${zone}" "${cluster}"
    fi
}

# Function to retrieve SSH key from Secret Manager
function retrieve_ssh_key() {
    echo "Retrieving SSH key from Secret Manager"
    mkdir -p /root/.ssh
    gcloud secrets versions access latest --secret="${SSH_KEY_SECRET_NAME}" > /root/.ssh/cloud_build_key
    chmod 600 /root/.ssh/cloud_build_key

    # Generate public key  
    ssh-keygen -y -f /root/.ssh/cloud_build_key > /root/.ssh/cloud_build_key.pub    
}

# Function to set up SSH tunnel
function setup_ssh_tunnel() {
    if [[ -n "${BASTION_HOST_INSTANCE_NAME:-}" && -n "${BASTION_HOST_ZONE:-}" ]]; then
        retrieve_ssh_key

        echo "Starting SSH tunnel to bastion host"
        gcloud compute ssh "${BASTION_HOST_INSTANCE_NAME}" \
            --tunnel-through-iap \
            --zone "${BASTION_HOST_ZONE}" \
            --ssh-key-file /root/.ssh/cloud_build_key \
            -- -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -NL 127.0.0.1:8888:127.0.0.1:8888 &

        # Wait a few seconds to ensure the tunnel is established
        sleep 10

        export HTTPS_PROXY="http://127.0.0.1:8888"

        if [[ "${DEBUG:-}" = true ]]; then
            echo "Checking SSH tunnel status"
            pgrep -fl 127.0.0.1:8888

            echo "Testing kubectl config"
            kubectl config view
        fi
    fi
}

# Function to install Helm plugins
function install_helm_plugins() {
    if [[ -n "${GCS_PLUGIN_VERSION:-}" ]]; then
        echo "Installing helm GCS plugin version ${GCS_PLUGIN_VERSION}"
        helm plugin install https://github.com/nouney/helm-gcs --version "${GCS_PLUGIN_VERSION}"
    fi

    if [[ -n "${DIFF_PLUGIN_VERSION:-}" ]]; then
        echo "Installing helm DIFF plugin version ${DIFF_PLUGIN_VERSION}"
        helm plugin install https://github.com/databus23/helm-diff --version "${DIFF_PLUGIN_VERSION}"
    fi
}

# Function to install Helmfile
function install_helmfile() {
    if [[ -n "${HELMFILE_VERSION:-}" ]]; then
        echo "Installing Helmfile version ${HELMFILE_VERSION}"
        curl -SsL "https://github.com/helmfile/helmfile/releases/download/${HELMFILE_VERSION}/helmfile_linux_amd64" > helmfile
        chmod 700 helmfile
    fi
}

# Function to add Helm repo
function add_helm_repo() {
    if [[ -n "${HELM_REPO_NAME:-}" && -n "${HELM_REPO_URL:-}" ]]; then
        echo "Adding chart helm repo ${HELM_REPO_URL}"
        helm repo add "${HELM_REPO_NAME}" "${HELM_REPO_URL}"
    fi

    echo "Running: helm repo update"
    helm repo list && helm repo update || true
}

# Main script execution
function main() {
    trap 'error_exit' ERR

    if [[ $(kubectl config current-context 2> /dev/null) == "" && "${SKIP_CLUSTER_CONFIG:-}" != true ]]; then
        get_cluster_credentials
    fi

    setup_ssh_tunnel
    install_helm_plugins
    install_helmfile
    add_helm_repo

    if [[ "${DEBUG:-}" = true ]]; then
        echo "Running: helm $@"
    fi

    helm "$@"
}

# Function to handle errors
function error_exit() {
    echo "Error occurred in script execution. Exiting."
    exit 1
}

# Run the main function
main "$@"
