#!/bin/sh

# Script to manage Google Cloud and Kubernetes secrets.
# 
# This script provides functions to:
# - Log messages to the console and a log file.
# - Fetch and export secrets from Google Cloud Secret Manager.
# - Retrieve and save Kubernetes secrets to specified files.
# - Set up Kubernetes context by fetching GKE cluster credentials.
#
# Functions:
# 1. log_message(message): Logs a message with a timestamp.
# 2. fetch_and_export_secret(secret_name, version, env_var_name, write_to_file, [env_file]): Fetches a secret from Google Cloud Secret Manager and optionally writes it to a file.
# 3. fetch_and_save_k8s_secret(secret_name, namespace, dir): Fetches a Kubernetes secret and saves its contents to specified files in a directory.
# 4. fetch_gke_cluster_credentials(cluster_name, location, project_id): Sets up Kubernetes context by fetching credentials for a specified GKE cluster.
#
# Usage:
# This script is designed to be sourced or executed in a shell environment with the appropriate permissions and configurations for Google Cloud and Kubernetes.
#
# Note:
# - Ensure that `gcloud`, `kubectl`, and `jq` are installed and configured.
# - The script requires environment variables and permissions to access Google Cloud and Kubernetes resources.
#
# Copyright 2024 Translucent Computing Inc.

set -eu  # Exit immediately if a command exits with a non-zero status or an undefined variable is used.

# Logs a message to the console and to a log file.
# Parameters:
#   $1 - The message to log.
log_message() {
    if [ -n "${LOG_FILE}" ]; then
        if [ ! -f "${LOG_FILE}" ]; then
            # Create the log file if it doesn't exist
            touch "${LOG_FILE}"
        fi
        echo "$(date +"%Y-%m-%d %T"): $1" | tee -a "$LOG_FILE"
    else
        echo "$(date +"%Y-%m-%d %T"): $1"
    fi   
}

# Fetches and exports a secret from Google Cloud Secret Manager.
# Optionally, writes the secret to a specified environment file.
#
# Parameters:
#   $1 - Secret name in Google Cloud Secret Manager.
#   $2 - Secret version.
#   $3 - Environment variable name to store the secret.
#   $4 - Flag to write the secret to the file (true/false).
#   $5 - Optional environment file path.
#
# Returns:
#   0 on success, 1 on failure.
fetch_and_export_secret() {
    secret_name=${1:?"Secret name not provided"}
    version=${2:?"Version not provided"}
    env_var_name=${3:?"Environment variable name not provided"}
    write_to_file=${4:?"Write to file flag not provided"}
    env_file=${5:-}

    log_message "Retrieving secret: $secret_name (version $version)"
    if secret_value=$(gcloud secrets versions access $version --secret="$secret_name"); then
        export $env_var_name="$secret_value"
        log_message "Exported $env_var_name"

        if [ "$write_to_file" = true ] && [ -n "$env_file" ]; then            
            # Check if file is empty to determine whether to prepend a comma
            if [ -s "$env_file" ]; then
                # File is not empty, prepend a comma
                if ! echo -n "," >> "$env_file"; then
                    log_message "Failed to write to file: $env_file"
                    return 1
                fi
            fi

            # Append the new environment variable and its value
            if ! echo -n "$env_var_name='$secret_value'" >> "$env_file"; then
                log_message "Failed to write to file: $env_file"
                return 1
            fi

            log_message "Written $env_var_name to file"
        fi
    else
        log_message "Failed to retrieve secret: $secret_name"
        return 1
    fi
}

# Retrieves a specified Kubernetes secret and writes its contents to files in a specified directory.
# Before saving new files, it cleans up any existing files in the directory.
#
# Parameters:
#   $1 - secret_name: The name of the Kubernetes secret to fetch.
#   $2 - namespace: The Kubernetes namespace where the secret is located.
#   $3 - dir: The directory where the secret's contents will be saved.
#        The function expects this directory to exist and have appropriate write permissions.
#
# Files Created:
#   - ca.crt: Contains the CA certificate extracted from the secret.
#   - tls.crt: Contains the TLS certificate extracted from the secret.
#   - tls.key: Contains the TLS key extracted from the secret.
#
# Returns:
#   0 on success, 1 on failure.
fetch_and_save_k8s_secret() {
    secret_name=${1:?"Secret name not provided"}
    namespace=${2:?"Namespace not provided"}
    dir=${3:?"Directory path not provided"}

    # Ensure the directory exists
    if [ ! -d "${dir}" ]; then
        log_message "Creating directory ${dir}."
        mkdir -p "${dir}"
        if [ $? -ne 0 ]; then
            log_message "Failed to create directory ${dir}"
            return 1
        fi
    fi

    # Clean up any existing files in the directory
    log_message "Cleaning up existing files in ${dir}."
    rm -f "${dir}"/*

    log_message "Fetching Kubernetes secret: $secret_name from namespace $namespace."
    if secret=$(kubectl get secret "$secret_name" -n "$namespace" -o json); then
        echo "$secret" | jq -r '.data["ca.crt"]' | base64 --decode > "${dir}/ca.crt"
        echo "$secret" | jq -r '.data["tls.crt"]' | base64 --decode > "${dir}/tls.crt"
        echo "$secret" | jq -r '.data["tls.key"]' | base64 --decode > "${dir}/tls.key"
        log_message "Successfully saved Kubernetes secret to ${dir}/ca.crt, ${dir}/tls.crt, and ${dir}/tls.key."
    else
        log_message "Failed to fetch Kubernetes secret: $secret_name"
        return 1
    fi
}

# Sets up the Kubernetes context by fetching the credentials for a GKE cluster.
#
# Parameters:
#   $1 - cluster_name: The name of the GKE cluster.
#   $2 - location: The location (zone or region) of the GKE cluster.
#   $3 - project_id: Google Cloud project ID.
fetch_gke_cluster_credentials() {
    cluster_name=${1:?"Cluster name not provided"}
    location=${2:?"Cluster location not provided"}
    project_id=${3:?"Project ID not provided"}

    CMD="gcloud container clusters get-credentials ${cluster_name} --project ${project_id} --internal-ip"

    LOCATION_TYPE=$(echo "${location}" | grep -o "-" | wc -l)
    if [ "$LOCATION_TYPE" -eq 2 ]; then
        CMD="${CMD} --zone ${location}"
    else
        CMD="${CMD} --region ${location}"
    fi

    log_message "Fetching GKE cluster credentials for cluster: ${cluster_name}, location: ${location}"
    
    if ! $CMD; then
        log_message "Failed to fetch GKE cluster credentials for cluster: ${cluster_name}, location: ${location}"
        return 1
    fi
}

# Handles the response from curl commands
# Args:
#   status: The exit status of the curl command
#   response: The output of the curl command
handle_curl_response() {
    status="$1"
    response="$2"

    # Check for error in the response or non-zero exit status
    if [ "$status" -ne 0 ] || echo "$response" | grep -q "error"; then
        log_message "Curl request failed with status $status: $response"
        return 1
    fi

    # Explicitly signal success
    return 0
}

# Validates the Vault configuration
# Checks if VAULT_TOKEN and VAULT_ADDR are set
validate_vault_config() {
    if [ -z "${vault_token:-}" ] || [ -z "${vault_addr:-}" ]; then
        log_message "Vault token or address is not set."
        return 1
    fi

    # Explicitly signal success
    return 0
}

# Reads data from a KV2 Vault secret engine, with optional version parameter. If a specific
# version is not required, use "-" to fetch the latest version of the secret.
# Args:
#   vault_token: Token for Vault authentication.
#   vault_addr: Vault server address.
#   kv_path: KV mount path in Vault.
#   secret_path: Path where the secret is stored.
#   version: (optional) Specifies the version of the secret to retrieve. Use "-" to indicate
#            that the latest version should be returned. If a specific version is required,
#            provide the version number as an argument.
# Additional arguments after these five are treated as curl options for making the HTTP request.
read_kv2_secret() {
    vault_token="$1"
    vault_addr="$2"
    vault_cacert="$3"
    vault_client_cert="$4"
    vault_client_key="$5"
    kv_path="$6"
    secret_path="$7"
    version="$8"
    
    # Validate the version argument: it must be "-" or a positive integer.
    if ! echo "$version" | grep -Eq '^[0-9]+$|^-'; then
        log_message "Error: version must be a positive integer or -"
        return 1
    fi

    # Check if the version argument is "-", which is used to fetch the latest version.
    # If so, reset the version variable to an empty string to omit the version parameter in the URL.
    if [ "$version" = "-" ]; then
        version=""
    fi

    # Validate Vault configuration
    validate_vault_config || return 1

    # Construct the URL for accessing the secret. Include the version query parameter only
    # if a specific version is requested.
    url="${vault_addr}/v1/${kv_path}/data/${secret_path}"
    if [ -n "$version" ] && [ "$version" != "0" ]; then
        url="${url}?version=${version}"
    fi

    # Use curl to send an HTTP GET request to the Vault server to read the secret.
    # Pass along any specified curl options.
    response=$(curl --location --silent --fail --cacert ${vault_cacert} --cert ${vault_client_cert} --key ${vault_client_key} \
        --header "X-Vault-Token: $vault_token" \
        --request GET \
        "$url")

    # Handle the response from curl. Check for success and process or report errors as necessary.
    handle_curl_response $? "$response" || return 1

    # If the request was successful, parse the response to extract the secret data using jq.
    echo "$response" | jq '.data.data'
}
