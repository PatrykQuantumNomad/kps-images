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

check_command jq curl base64

# Retrieves a secret stored in Google Cloud Secret Manager. This function
# is specifically designed to interact with the Google Cloud Secret Manager API
# to fetch a secret (token) that is critical for further operations in the script.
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


# Function to check if a secret exists in Google Cloud Secret Manager
secret_exists() {
    local project_id=$1
    local secret_name=$2
    local access_token=$3

    response=$(curl --silent --fail --header "Authorization: Bearer ${access_token}" \
        --header 'Accept: application/json' \
        "https://secretmanager.googleapis.com/v1/projects/${project_id}/secrets/${secret_name}")

    if echo "$response" | grep -q "error"; then
        return 1
    fi
    return 0
}

# Creates a new secret in Google Cloud Secret Manager. This function is used to
# define a new secret container in the Secret Manager, which can later be used to
# store actual secret values.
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

    response=$(curl --silent --fail \
        --header "Authorization: Bearer ${access_token}" \
        --header "Content-Type: application/json" \
        --header "Accept: application/json" \
        --data "${body_data}" \
        "https://secretmanager.googleapis.com/v1/projects/${project_id}/secrets?secretId=${secret_name}")

    if echo "$response" | grep -q "error"; then
        return 1
    fi
    return 0
}

# Stores a given secret value in an existing secret container in Google Cloud Secret Manager.
# This function is used to add a new version of a secret with the specified value to the
# specified secret container.
store_secret() {
    local project_id=$1
    local secret_name=$2
    local secret_value=$3
    local access_token=$4

    local payload=$(echo -n "${secret_value}" | base64)
    local body_data="{\"payload\":{\"data\":\"${payload}\"}}"

    response=$(curl --silent --fail \
        --header "Authorization: Bearer ${access_token}" \
        --header "Content-Type: application/json" \
        --header "Accept: application/json" \
        --data "$body_data" \
        "https://secretmanager.googleapis.com/v1/projects/${project_id}/secrets/${secret_name}:addVersion")

    if echo "$response" | grep -q "error"; then
        return 1
    fi
    return 0
}
