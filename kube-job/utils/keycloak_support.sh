#!/usr/bin/env bash

# This script provides utility functions to interact with Keycloak via its REST API.
# It includes functions to get an access token and to create a Keycloak client.
# Ensure that sensitive information is securely handled and not exposed in logs or to unauthorized users.

# Bash safeties: exit on error, no unset variables, pipelines can't hide errors
set -o errexit -o nounset -o pipefail

# Get the directory of the current script
DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
source "$DIR/helper.sh"

# Validates necessary input is not empty
validate_input() {
    local input="$1"
    local input_name="$2"
    if [[ -z "$input" ]]; then
        log ERROR "Error: $input_name is required and cannot be empty."
        exit 1
    fi
}

# Function to log in to Keycloak and retrieve an access token
get_access_token() {
    local kc_addr="$1"
    local kc_realm="$2"
    local kc_username="$3"
    local kc_password="$4"

    # Validate input parameters
    validate_input "$kc_addr" "Keycloak address"
    validate_input "$kc_realm" "Keycloak realm"
    validate_input "$kc_username" "Username"
    validate_input "$kc_password" "Password"
    
    log "Retrieving Access Token for realm $kc_realm..."
    local response=$(curl --silent --fail --location --request POST \
        --header "Content-Type: application/x-www-form-urlencoded" \
        --data-urlencode "client_id=admin-cli" \
        --data-urlencode "username=$kc_username" \
        --data-urlencode "password=$kc_password" \
        --data-urlencode "grant_type=password" \
        "${kc_addr}/realms/${kc_realm}/protocol/openid-connect/token")

    if echo "$response" | jq -e .access_token >/dev/null 2>&1; then
        # Extract and echo the access token to stdout
        echo "$response" | jq -r ".access_token"
    else
        log ERROR "Error retrieving access token" 
        exit 1
    fi
}

# Function to create a Keycloak client
create_keycloak_client() {
    local kc_addr="$1"
    local kc_realm="$2"
    local access_token="$3"
    local client_config="$4"

    # Extract clientId from the client_config (assuming it's JSON and jq is installed)
    local client_id=$(echo "$client_config" | jq -r .clientId)

    # Validate input parameters
    validate_input "$kc_addr" "Keycloak address"
    validate_input "$kc_realm" "Keycloak realm"
    validate_input "$access_token" "Access token"
    validate_input "$client_config" "Client configuration"
    validate_input "$client_id" "Client ID"

    log "Checking if Keycloak client with ID $client_id already exists..."

    # Find the client ID of the existing client (if it exists)
    local existing_client_id=$(curl --silent --fail --location --request GET \
        "${kc_addr}/admin/realms/${kc_realm}/clients?clientId=${client_id}" \
        --header "Authorization: Bearer $access_token" | jq -r '.[0].id // empty')

    if [[ -n "$existing_client_id" ]]; then
        log "Client with ID $client_id already exists. Deleting existing client..."
        # Delete the existing client
        if ! curl --silent --fail --location --request DELETE \
            "${kc_addr}/admin/realms/${kc_realm}/clients/${existing_client_id}" \
            --header "Authorization: Bearer $access_token"; then
            
            log ERROR "Error deleting existing Keycloak client"
            exit 1
        fi
    fi

    log "Creating Keycloak client..."
    if ! curl --silent --fail --location --request POST \
        "${kc_addr}/admin/realms/${kc_realm}/clients" \
        --header 'Content-Type: application/json' \
        --header "Authorization: Bearer $access_token" \
        --data-raw "$client_config"; then

        log ERROR "Error creating Keycloak client"
        exit 1
    fi
}

# Function to retrieve a client ID by its clientId (name)
get_client_id() {
    local kc_addr="$1"
    local kc_realm="$2"
    local access_token="$3"
    local client_id="$4" # This is the clientId (name), not the Keycloak internal ID

    log "Retrieving Keycloak client ID for client: $client_id"
    CLIENT_ID=$(curl \
        --silent \
        --fail \
        --location \
        --request GET \
        "${kc_addr}/admin/realms/${kc_realm}/clients?clientId=${client_id}" \
        --header 'Content-Type: application/json' \
        --header "Authorization: Bearer ${access_token}" \
        | jq -r ".[] | select(.clientId == \"${client_id}\") | .id")

    if [[ -z "$CLIENT_ID" ]]; then
        log ERROR "Error: Client ID for client $client_id could not be retrieved."
        exit 1
    fi

    echo "$CLIENT_ID"
}

# Function to retrieve service account user ID for a client
get_service_account_user_id() {
    local kc_addr="$1"
    local kc_realm="$2"
    local access_token="$3"
    local client_id="$4" # This is the Keycloak internal ID of the client

    log "Retrieving service account user ID for client ID: $client_id"
    SERVICE_ACCOUNT_ID=$(curl \
        --silent \
        --fail \
        --location \
        --request GET \
        --header 'Content-Type: application/json' \
        --header "Authorization: Bearer ${access_token}" \
        "${kc_addr}/admin/realms/${kc_realm}/clients/${client_id}/service-account-user" \
        | jq -r '.id')

    echo "$SERVICE_ACCOUNT_ID"
}

# Function to assign the 'admin' role to a service account
assign_admin_role() {
    local kc_addr="$1"
    local kc_realm="$2"
    local access_token="$3"
    local service_account_id="$4"

    # Retrieve admin role JSON representation
    ADMIN_ROLE=$(curl \
        --silent \
        --fail \
        --location \
        --request GET \
        --header 'Content-Type: application/json' \
        --header "Authorization: Bearer ${access_token}" \
        "${kc_addr}/admin/realms/${kc_realm}/roles/admin" \
        | jq --compact-output)

    # Check if the admin role was successfully retrieved
    if [[ -z "$ADMIN_ROLE" ]] || [[ "$ADMIN_ROLE" == "null" ]]; then
        log ERROR "Error: admin role does not exist."
        return 1
    fi

    # Assign role
    log "Assigning admin role to service account ID: $service_account_id"
    curl \
        --silent \
        --fail \
        --location \
        --header 'Content-Type: application/json' \
        --header "Authorization: Bearer ${access_token}" \
        --request POST \
        --data "[$ADMIN_ROLE]" \
        "${kc_addr}/admin/realms/${kc_realm}/users/${service_account_id}/role-mappings/realm"
}

# Function to retrieve a client's secret
get_client_secret() {
    local kc_addr="$1"
    local kc_realm="$2"
    local access_token="$3"
    local client_id="$4" # This is the Keycloak internal ID of the client

    log "Retrieving client secret for client ID: $client_id"
    CLIENT_SECRET=$(curl \
        --silent \
        --fail \
        --location \
        --request GET \
        --header 'Content-Type: application/json' \
        --header "Authorization: Bearer ${access_token}" \
        "${kc_addr}/admin/realms/${kc_realm}/clients/${client_id}/client-secret" \
        | jq -r '.value')

    echo "$CLIENT_SECRET"
}