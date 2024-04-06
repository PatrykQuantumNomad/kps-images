#!/usr/bin/env bash

# This script provides utility functions for interacting with HashiCorp Vault.
# It includes functions to convert HCL to JSON, create policies, generate passwords,
# enable 'userpass' authentication, and create new users in Vault.
#
# Dependencies: Requires 'jq' and 'curl' to parse JSON and interact with Vault API.
# 
# Copyright 2024 Translucent Computing Inc.

# Bash safeties: exit on error, no unset variables, pipelines can't hide errors
set -o errexit -o nounset -o pipefail

# Get the directory of the current script
DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
source "$DIR/helper.sh"

# Check for the required commands jq and curl
check_command jq curl

# Function to convert HCL to JSON
# Args:
#   hcl_file: The HCL file to be converted
convert_hcl_to_json() {
    local hcl_file=$1

    # Check if the HCL file exists
    if [[ ! -f "$hcl_file" ]]; then
        log "HCL file not found: $hcl_file"
        return 1
    fi

    # Convert HCL file content to a single line JSON string
    local single_line
    single_line=$(cat "${hcl_file}" | sed -e ':a' -e 'N' -e '$!ba' -e 's/\n/\\n/g' -e 's/"/\\"/g')

    # Output the JSON string
    echo "{\"policy\" : \"${single_line}\"}"
}

# Handles the response from curl commands
# Args:
#   status: The exit status of the curl command
#   response: The output of the curl command
handle_curl_response() {
    local status=$1
    local response=$2

    # Check for error in the response or non-zero exit status
    if [[ $status -ne 0 ]] || echo "$response" | grep -q "error"; then
        log ERROR "Curl request failed with status $status: $response"
        return 1
    fi

    # Explicitly signal success
    return 0
}

# Validates the Vault configuration
# Checks if VAULT_TOKEN and VAULT_ADDR are set
validate_vault_config() {
    if [[ -z "${vault_token}" ]] || [[ -z "${vault_addr}" ]]; then
        log ERROR "Vault token or address is not set."
        return 1
    fi

    # Explicitly signal success
    return 0
}

# Creates a policy in a Vault server
# Args:
#   vault_token: Token for Vault authentication
#   vault_addr: Vault server address
#   policy_file: File containing the policy definition
#   policy_name: Name to be assigned to the policy
#   policy_type: Type of policy (e.g., 'admin', 'password')
create_policy() {
    local vault_token=$1
    local vault_addr=$2
    local policy_file=$3
    local policy_name=$4
    local policy_type=$5
    shift 5
    local curl_opts=("$@")    
    local url_path=""

    # Validate Vault configuration
    validate_vault_config || return 1

    # Determine the URL path based on policy type
    if [ "$policy_type" == "admin" ]; then
        url_path="/v1/sys/policy/${policy_name}"
    elif [ "$policy_type" == "password" ]; then
        url_path="/v1/sys/policies/password/${policy_name}"
    else
        log ERROR "Invalid policy type: $policy_type"
        return 1
    fi

    # Create the policy in Vault
    local response
    response=$(curl "${curl_opts[@]}" \
        --header "X-Vault-Token: ${vault_token}" \
        --request POST \
        --data "$(convert_hcl_to_json "${policy_file}")" \
        "${vault_addr}${url_path}")

    local curl_status=$?  # Capture the exit status of curl immediately
 
    handle_curl_response $curl_status "$response"
    return $?  # Return the exit status of handle_curl_response
}

# Generates a password using a specified policy in Vault
# Args:
#   vault_token: Token for Vault authentication
#   vault_addr: Vault server address
#   policy_name: Name of the password policy
generate_password() {
    local vault_token=$1
    local vault_addr=$2
    local policy_name=$3
    shift 3
    local curl_opts=("$@")  

    # Validate Vault configuration
    validate_vault_config || return 1

    # Generate password based on the policy
    curl "${curl_opts[@]}" \
        --header "X-Vault-Token: ${vault_token}" \
        --request GET \
        "${vault_addr}/v1/sys/policies/password/${policy_name}/generate" \
        | jq -r ".data.password"
}

# Enables 'userpass' authentication method in Vault
# Args:
#   vault_token: Token for Vault authentication
#   vault_addr: Vault server address
enable_userpass_auth() {
    local vault_token=$1
    local vault_addr=$2
    shift 2
    local curl_opts=("$@")  

    # Validate Vault configuration
    validate_vault_config || return 1

    # Check if 'userpass' authentication is enabled
    local enable_flag
    enable_flag=$(curl "${curl_opts[@]}" \
        --header "X-Vault-Token: ${vault_token}" \
        --request GET \
        "${vault_addr}/v1/sys/auth" | jq -r '.data["userpass/"] != null')

    # Enable 'userpass' authentication if not already enabled
    if [[ "$enable_flag" == "true" ]]; then
        log ERROR "Userpass already enabled."
    else
        log "Enabling userpass authentication in Vault"
        curl "${curl_opts[@]}" \
            --header "X-Vault-Token: ${vault_token}" \
            --request POST \
            --data '{"type":"userpass"}' \
            "${vault_addr}/v1/sys/auth/userpass"
    fi
}

# Creates a new user in Vault using 'userpass' authentication method
# Args:
#   vault_token: Token for Vault authentication
#   vault_addr: Vault server address
#   user_name: Username for the new user
#   user_password: Password for the new user
#   policies: Policies to assign to the user's token
create_vault_user() {    
    local vault_token=$1
    local vault_addr=$2
    local user_name=$3
    local user_password=$4
    local policies=$5
    shift 5
    local curl_opts=("$@")  

    # Validate Vault configuration
    validate_vault_config || return 1

    # Create a new user in Vault
    curl "${curl_opts[@]}" \
        --header "X-Vault-Token: ${vault_token}" \
        --request POST \
        --data "{\"password\":\"${user_password}\",\"token_policies\":\"${policies}\"}" \
        "${vault_addr}/v1/auth/userpass/users/${user_name}"
}

# Stores data in a KV2 Vault secret engine
# Args:
#   vault_token: Token for Vault authentication
#   vault_addr: Vault server address
#   kv_path: KV mount path in Vault
#   secret_path: Path where the secret will be stored
#   secret_data: Data to be stored as a JSON string
store_kv2_secret() {
    local vault_token=$1
    local vault_addr=$2
    local kv_path=$3
    local secret_path=$4
    local secret_data=$5
    shift 5
    local curl_opts=("$@")

    # Validate Vault configuration
    validate_vault_config || return 1

    # Store the secret in the KV2 engine
    local response
    response=$(curl "${curl_opts[@]}" \
        --header "X-Vault-Token: ${vault_token}" \
        --header "Content-Type: application/json" \
        --request POST \
        --data "${secret_data}" \
        "${vault_addr}/v1/${kv_path}/data/${secret_path}")

    local curl_status=$?  # Capture the exit status of curl immediately
    handle_curl_response $curl_status "$response"
    return $?  # Return the exit status of handle_curl_response
}

# Rotate root database password
# Args:
#   vault_token: Token for Vault authentication
#   vault_addr: Vault server address
#   db_path: Database path in Vault
#   db_name: Name of the database connection
#   Additional arguments will be treated as options for the curl command
rotate_root_db_password() {
    local vault_token=$1
    local vault_addr=$2
    local db_path=$3
    local db_name=$4
    shift 4
    local curl_opts=("$@")

    # Validate Vault configuration
    validate_vault_config || return 1

    # Rotate the root password
    local response
    response=$(curl "${curl_opts[@]}" \
        --header "X-Vault-Token: ${vault_token}" \
        --request POST \
        "${vault_addr}/v1/${db_path}/rotate-root/${db_name}")

    local curl_status=$?  # Capture the exit status of curl immediately
    handle_curl_response $curl_status "$response"
    return $?  # Return the exit status of handle_curl_response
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
    local vault_token=$1
    local vault_addr=$2
    local kv_path=$3
    local secret_path=$4
    local version=$5  # The version can be a specific version number or "-" for the latest version.
    shift 5
    local curl_opts=("$@") # Store any additional arguments as curl options.

    # Validate the version argument: it must be "-" or a positive integer.
    if [[ ! "$version" =~ ^[0-9]+$ ]] && [[ "$version" != "-" ]]; then
        log ERROR "Error: version must be a positive integer or '-'" >&2
        return 1
    fi

    # Check if the version argument is "-", which is used to fetch the latest version.
    # If so, reset the version variable to an empty string to omit the version parameter in the URL.
    if [[ "$version" == "-" ]]; then
        version=""
    fi

    # Validate Vault configuration
    validate_vault_config || return 1

    # Construct the URL for accessing the secret. Include the version query parameter only
    # if a specific version is requested.
    local url="${vault_addr}/v1/${kv_path}/data/${secret_path}"
    if [[ -n "$version" && "$version" != "0" ]]; then
        url="${url}?version=${version}"
    fi

    # Use curl to send an HTTP GET request to the Vault server to read the secret.
    # Pass along any specified curl options.
    local response
    response=$(curl "${curl_opts[@]}" \
        --header "X-Vault-Token: ${vault_token}" \
        --request GET \
        "$url")

    # Handle the response from curl. Check for success and process or report errors as necessary.
    handle_curl_response $? "$response" || return 1
    
    # If the request was successful, parse the response to extract the secret data using jq.
    echo "$response" | jq '.data.data'
}
