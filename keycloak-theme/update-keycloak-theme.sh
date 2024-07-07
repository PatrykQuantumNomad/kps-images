#!/bin/bash

# Variables
KEYCLOAK_SERVER="localhost:8080"
REALM="master"
CLIENT_ID="admin-cli"
USERNAME="admin"
PASSWORD="admin"
THEME="kubert-theme"

# Function to print an error message and exit
function error_exit {
  echo "$1" 1>&2
  exit 1
}

# Obtain access token
echo "Obtaining access token..."
response=$(curl -s -X POST "http://${KEYCLOAK_SERVER}/realms/${REALM}/protocol/openid-connect/token" \
  -H "Content-Type: application/x-www-form-urlencoded" \
  -d "grant_type=password" \
  -d "client_id=${CLIENT_ID}" \
  -d "username=${USERNAME}" \
  -d "password=${PASSWORD}" \
  -d "scope=openid")

# Extract access token
accessToken=$(echo $response | jq -r .access_token)
if [ "$accessToken" == "null" ] || [ -z "$accessToken" ]; then
  error_exit "Failed to obtain access token. Response: $response"
else
  echo "Access token obtained successfully."
fi

# Display the obtained access token (for debugging purposes)
echo "Access Token: $accessToken"

# Perform GET request to verify access
echo "Performing GET request to verify access..."
realmResponse=$(curl -s -X GET "http://${KEYCLOAK_SERVER}/admin/realms/${REALM}" \
  -H "Authorization: Bearer $accessToken" \
  -H "Content-Type: application/json")

if [ $? -ne 0 ]; then
  error_exit "GET request failed."
else
  echo "GET request successful. Realm information:"
  echo $realmResponse | jq .
fi

# Update login theme
echo "Updating login theme..."
updateResponse=$(curl -s -X PUT "http://${KEYCLOAK_SERVER}/admin/realms/${REALM}" \
  -H "Authorization: Bearer $accessToken" \
  -H "Content-Type: application/json" \
  -d '{
        "realm": "'${REALM}'",
        "loginTheme": "'${THEME}'"
      }')

if [ $? -ne 0 ]; then
  error_exit "Failed to update login theme. Response: $updateResponse"
else
  echo "Login theme updated successfully to the following theme: $THEME"
  echo $updateResponse | jq .
fi
