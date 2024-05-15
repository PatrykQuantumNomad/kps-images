#!/bin/sh

# This script retrieves and configures necessary secrets for Terraform with Vault and Keycloak.
# It reads environment variables from a specified file, logs into Vault, retrieves Keycloak client credentials,
# and appends these credentials to the environment file in CSV format.
#
# Usage:
#   ./your_script_name.sh <environment> <bucket> <project> <region> <zone> <impersonate_service_account>
#
# Configuration:
#   The script retrieves VAULT_ADDR, KEYCLOAK_CLIENT_TERRAFORM_PATH, and KV_PATH from Terraform outputs.
#   ENV_VAULT_FILE: Path to the environment variables file (set externally).
#   LOG_FILE: Path to the log file (set externally).
#
# Dependencies:
#   - jq: Command-line JSON processor.
#   - curl: Tool for transferring data with URLs.
#   - terraform: Terraform CLI tool.
#   - Environment variables file should be set before running this script.
#   - The secret_retrieval_support.sh utility script should be accessible.
#
# Example Invocation:
#   LOG_FILE=/path/to/log_file ENV_VAULT_FILE=/path/to/env_file ./your_script_name.sh <environment> <bucket> <project> <region> <zone> <impersonate_service_account>
#
# Copyright 2024 Translucent Computing Inc.

set -eu # Exit immediately if a command exits with a non-zero status or an undefined variable is used.

# Validate script arguments
if [ $# -ne 6 ]; then
    echo "Error: Invalid number of arguments."
    echo "Usage: $0 <environment> <bucket> <project> <region> <zone> <impersonate_service_account>"
    exit 1
fi

# Read script argument
environment=$1
bucket=$2
project=$3
region=$4
zone=$5
impersonate_service_account=$6

# Ensure ENV_VAULT_FILE is set
if [ -z "${ENV_VAULT_FILE:-}" ]; then
    echo "Error: ENV_VAULT_FILE is not set."
    exit 1
fi

# Read the environment variables file and process the variables
while IFS= read -r line; do
  # Remove trailing double quotes if present
  line=$(echo "$line" | sed 's/"$//')
  
  # Split by commas
  IFS=','

  # Iterate through the variables
  for var in $line; do
    # Remove single quotes around values
    cleaned_var=$(echo "$var" | sed "s/'//g")
    # Export the variable
    eval "export $cleaned_var"
  done
done < ${ENV_VAULT_FILE}

# Ensure LOG_FILE is set
if [ -z "${LOG_FILE:-}" ]; then
    echo "Error: LOG_FILE is not set."
    exit 1
fi

# Navigate to the tf_keycloak directory
cd /kubert/scripts/tf_keycloak

# Initialize Terraform and retrieve outputs
terraform init
terraform apply -var="environment=${environment}" \
                -var="bucket=${bucket}" \
                -var="project=${project}" \
                -var="region=${region}" \
                -var="zone=${zone}" \
                -var="impersonate_service_account=${impersonate_service_account}" \
                -auto-approve

# Retrieve configuration variables from Terraform remote states
VAULT_ADDR=$(terraform output -raw vault_address)
KEYCLOAK_CLIENT_TERRAFORM_PATH=$(terraform output -raw keycloak_client_terraform_path)
KV_PATH=$(terraform output -raw kv_path)

# Navigate back to the original directory
cd -

# Source utility scripts for additional functionality
. /kubert/utils/sh/secret_retrieval_support.sh

# Login as Terraform user into Vault and retrieve vault token
log_message "Retrieve Vault token"
VAULT_TOKEN=$(curl --location --silent --fail --cacert ${VAULT_CACERT} --cert ${VAULT_CLIENT_CERT} --key ${VAULT_CLIENT_KEY} \
    --request POST \
    --data "{\"password\": \"${TERRAFORM_VAULT_PASSWORD}\"}" \
    "${VAULT_ADDR}/v1/auth/userpass/login/${TERRAFORM_VAULT_USERNAME}" \
    | jq -r '.auth.client_token')

# Get keycloak password from vault
log_message "Read KV Keycloak Terraform client"
# add KV_PATH to the secret path to work with tf policy
CLIENT=$(read_kv2_secret "${VAULT_TOKEN}" "${VAULT_ADDR}" ${VAULT_CACERT} ${VAULT_CLIENT_CERT} ${VAULT_CLIENT_KEY} "${KV_PATH}" \
    "${KEYCLOAK_CLIENT_TERRAFORM_PATH}" "-" | jq -r '[.client_id, .client_secret] | @tsv')

# Read clientId and clientSecret
clientId=$(echo "$CLIENT" | awk '{print $1}')
clientSecret=$(echo "$CLIENT" | awk '{print $2}')

# Append client details to the environment file in CSV format
printf ",KEYCLOAK_CLIENT_ID=%s,KEYCLOAK_CLIENT_SECRET=%s" "$clientId" "$clientSecret" >> "$ENV_VAULT_FILE"

