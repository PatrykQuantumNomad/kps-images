#!/bin/bash

# Name of the Keycloak container
KEYCLOAK_CONTAINER_NAME=keycloak-theme-keycloak-1

# Path to the realm file
REALM_FILE=master-realm.json

# Wait for Keycloak to be fully up
echo "Waiting for Keycloak to be fully up..."
until docker exec $KEYCLOAK_CONTAINER_NAME curl -f http://localhost:8080/health/ready > /dev/null 2>&1; do
  sleep 5
done

# Import the realm
echo "Importing the realm..."
docker exec $KEYCLOAK_CONTAINER_NAME /opt/bitnami/keycloak/bin/kc.sh import --file /opt/bitnami/keycloak/data/import/$REALM_FILE --override true

echo "Realm imported successfully."