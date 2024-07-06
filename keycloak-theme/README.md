# Docker Image for keycloak theme

This repository provides a Docker Compose setup for testing Keycloak with a custom theme and PostgreSQL database.

## Prerequisites

- Docker
- Docker Compose

## Environment Variables

`local.env` file in the root directory contains the testing environment variables.

## Testing

### Building the Docker Image

To build the Docker image for Keycloak with the custom theme, run:

```sh
make build_image
```

### Starting the Docker Compose Setup

To start the Docker Compose setup, which includes both PostgreSQL and Keycloak, run:

```sh
make start
```

### Restarting the Docker Compose Setup

To restart the Docker Compose setup, run:

```sh
make restart
```

### Cleaning Up Docker Compose Volumes

To clean up Docker Compose volumes, which removes all persistent data, run:

```sh
make clean
```

### Accessing Keycloak

After starting the Docker Compose setup, you can access the Keycloak admin console at:

```sh
http://localhost:8080
```

### Importing the Realm into Keycloak

To import the master realm into Keycloak, run:

```sh
make import_realm
```

### Exporting the Realm from Keycloak

Deploying keycloak and log in, to create the admin user.
To export the master realm with the users, run:

```sh
make export_realm
```
