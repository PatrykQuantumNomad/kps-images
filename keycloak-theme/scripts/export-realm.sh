#!/bin/bash

# Name of the Keycloak container
KEYCLOAK_CONTAINER_NAME=keycloak-theme-keycloak-1

# Path to the export directory inside the container
EXPORT_DIR=/opt/bitnami/keycloak/data/export

# Path to the local export directory
LOCAL_EXPORT_DIR=./realms

# Name of the exported realm file
REALM_FILE=master-realm.json

# Create the export directory inside the container
docker exec $KEYCLOAK_CONTAINER_NAME mkdir -p $EXPORT_DIR

# Export the master realm
docker exec $KEYCLOAK_CONTAINER_NAME /opt/bitnami/keycloak/bin/kc.sh export --dir $EXPORT_DIR --realm master --users realm_file

# Copy the exported realm file to the local machine
docker cp $KEYCLOAK_CONTAINER_NAME:$EXPORT_DIR/$REALM_FILE $LOCAL_EXPORT_DIR/$REALM_FILE

echo "Master realm exported successfully to $LOCAL_EXPORT_DIR/$REALM_FILE."