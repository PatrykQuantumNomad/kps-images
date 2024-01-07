#!/usr/bin/env bash

# This script provides utility functions for interacting with Google Cloud Secret Manager.
# It includes functions to create, retrieve, check existence, and store secrets.
# Dependencies: curl, jq, base64
#
# Copyright 2024 Translucent Computing Inc.s

# Bash safeties: exit on error, no unset variables, pipelines can't hide errors
set -o errexit -o nounset -o pipefail

# Get the directory of the current script
DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
source "$DIR/helper.sh"

# Check for the required commands jq, curl, and base64
check_command jq curl base64

# Function to retrieve a secret stored in Google Cloud Secret Manager.
# Args:
#   project_id: Google Cloud project ID
#   secret_name: Name of the secret to retrieve
#   access_token: Access token for authentication
# Outputs the retrieved secret as plain text.
retrieve_secret() { 
    local project_id=$1
    local secret_name=$2
    local access_token=$3

    curl --silent --fail --header "Authorization: Bearer ${access_token}" \
        --header 'Accept: application/json' \
        --compressed \
        "https://secretmanager.googleapis.com/v1/projects/${project_id}/secrets/${secret_name}/versions/latest:access" \
        | jq -r ".payload.data" | base64 -d
}


# Function to check if a secret exists in Google Cloud Secret Manager.
# Args:
#   project_id: Google Cloud project ID
#   secret_name: Name of the secret to check
#   access_token: Access token for authentication
# Returns 0 if the secret exists, 1 otherwise.
secret_exists() {
    local project_id=$1
    local secret_name=$2
    local access_token=$3

    # Execute curl and capture the HTTP status code
    http_status=$(curl --silent --output /dev/null --write-out "%{http_code}" \
        --header "Authorization: Bearer ${access_token}" \
        --header 'Accept: application/json' \
        "https://secretmanager.googleapis.com/v1/projects/${project_id}/secrets/${secret_name}")

    # Return true if HTTP status is 200, false otherwise
    if [[ $http_status -eq 200 ]]; then
        return 0  # True: Secret exists
    else
        return 1  # False: Secret does not exist or other error
    fi
}

# Function to create a new secret container in Google Cloud Secret Manager.
# Args:
#   project_id: Google Cloud project ID
#   region: The region where to create the secret
#   secret_name: Name for the new secret
#   access_token: Access token for authentication
# Creates a new secret container, which can be used to store actual secret values.
create_secret() {
    local project_id=$1
    local region=$2
    local secret_name=$3
    local access_token=$4

    if secret_exists "$project_id" "$secret_name" "$access_token"; then
        log "Secret $secret_name already exists."
        return 0
    fi

    # Set the region where to create the secret
    body_data='{"replication":{"userManaged":{"replicas":[{"location":"'"$region"'"}]}},"labels":{"project":"kps"}}'

    # Temporary file to capture the response
    local response_file=$(mktemp)

    # Execute curl and capture the HTTP status code
    http_status=$(curl --silent --output "$response_file" --write-out "%{http_code}" \
        --header "Authorization: Bearer ${access_token}" \
        --header "Content-Type: application/json" \
        --header "Accept: application/json" \
        --data "${body_data}" \
        "https://secretmanager.googleapis.com/v1/projects/${project_id}/secrets?secretId=${secret_name}")

    # Check the HTTP status code
    if [[ $http_status -eq 200 ]]; then
        log "Secret $secret_name successfully created."
        rm "$response_file"
        return 0
    else
        log "Failed to create secret $secret_name. HTTP status: $http_status."
        rm "$response_file"
        return 1
    fi
}

# Function to store a secret value in an existing secret container in Google Cloud Secret Manager.
# Args:
#   project_id: Google Cloud project ID
#   secret_name: Name of the secret container
#   secret_value: The secret value to store
#   access_token: Access token for authentication
# Adds a new version of a secret with the specified value to the specified secret container.
store_secret() {
    local project_id=$1
    local secret_name=$2
    local secret_value=$3
    local access_token=$4

    local payload=$(echo -n "${secret_value}" | base64)
    local body_data="{\"payload\":{\"data\":\"${payload}\"}}"

    # Temporary file to capture the response
    local response_file=$(mktemp)

    # Execute curl and capture the HTTP status code
    http_status=$(curl --silent --output "$response_file" --write-out "%{http_code}" \
        --header "Authorization: Bearer ${access_token}" \
        --header "Content-Type: application/json" \
        --header "Accept: application/json" \
        --data "$body_data" \
        "https://secretmanager.googleapis.com/v1/projects/${project_id}/secrets/${secret_name}:addVersion")

    # Check the HTTP status code
    if [[ $http_status -eq 200 ]] || [[ $http_status -eq 201 ]]; then
        echo "Secret version for $secret_name successfully added."
        rm "$response_file"
        return 0
    else
        echo "Failed to store secret $secret_name. HTTP status: $http_status."
        if jq -e .error "$response_file" >/dev/null; then
            # Extract and print error details using jq
            error_message=$(jq -r .error.message "$response_file")
            echo "Error message: $error_message"
        else
            echo "Failed to parse JSON, or no error information provided."
        fi
        rm "$response_file"
        return 1
    fi
}
