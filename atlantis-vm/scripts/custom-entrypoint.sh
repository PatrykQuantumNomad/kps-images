#!/bin/sh

set -e

# Configure gcloud
/usr/local/bin/gcloud_setup.sh

# Function to fetch and export a secret
fetch_and_export_secret() {
    secret_name=$1
    version=$2
    env_var_name=$3
    echo "Retrieving secret: $secret_name (version $version)"
    secret_value=$(gcloud secrets versions access $version --secret="$secret_name")
    if [ $? -eq 0 ]; then
        export $env_var_name="$secret_value"        
        echo "Exported $env_var_name"
    else
        echo "Failed to retrieve secret: $secret_name"
    fi
}

# Fetch and export each secret with version 1
fetch_and_export_secret "tc-tekstack-kps-infracost-sm" "1" "INFRACOST_API_KEY"
fetch_and_export_secret "tc-tekstack-kps-bitbucket-username-sm" "1" "ATLANTIS_BITBUCKET_USER"
fetch_and_export_secret "tc-tekstack-kps-bitbucket-password-sm" "1" "ATLANTIS_BITBUCKET_TOKEN"
fetch_and_export_secret "tc-tekstack-kps-atlantis-api-sm" "1" "ATLANTIS_API_SECRET"
fetch_and_export_secret "tc-tekstack-kps-atlantis-web-username-sm" "1" "ATLANTIS_WEB_USERNAME"
fetch_and_export_secret "tc-tekstack-kps-atlantis-web-password-sm" "1" "ATLANTIS_WEB_PASSWORD"
fetch_and_export_secret "tc-tekstack-kps-kubert-slack-token-sm" "1" "ATLANTIS_SLACK_TOKEN"

# Read UID and GID from environment variables
# Provide default values if they are not set
UID=${ATLANTIS_UID:-1000}
GID=${ATLANTIS_GID:-1000}

# Update UID and GID of atlantis user
usermod -u $UID atlantis
groupmod -g $GID atlantis

# Execute the original entrypoint script with the desired command
exec docker-entrypoint.sh server
