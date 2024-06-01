# Dockerfile for building and running the Vault PKI Exporter application
# This Dockerfile uses a multi-stage build to create a minimal final image
# The first stage builds the application using a Go builder image
# The second stage copies the built application into a minimal Alpine image for execution

# Stage 1: Build the application
FROM golang:1.21-alpine3.19 AS builder
# Install git to handle dependencies
RUN apk add --no-cache git
# Set the working directory inside the builder container
WORKDIR /go/src/vault-pki-exporter
# Copy all files from the current directory to the working directory in the builder container
COPY . .
# Build the Go application and output the binary as 'vault-pki-exporter'
RUN go build -o vault-pki-exporter cmd/main.go

###################################################################

# Stage 2: Create the final image
FROM alpine:3.19.1

# Install Tini for the entry point
# Tini is a tiny but valid init for containers that ensures proper signal forwarding and process reaping

RUN apk add --no-cache tini

# Add a non-root user with a specific UID and GID
ARG UID=1500
ARG GID=1500
RUN addgroup -g ${GID} -S appgroup && adduser -u ${UID} -S appuser -G appgroup

# Copy the built binary from the builder container to the final image
COPY --from=builder /go/src/vault-pki-exporter/vault-pki-exporter /app/

# Set the working directory inside the final container
WORKDIR /app

# Change to non-root user
USER appuser

# Expose port 9333 to allow external access to the application
EXPOSE 9333

# Use Tini as the entry point
ENTRYPOINT ["/sbin/tini", "--"]
# Run the built application when the container starts
CMD ["./vault-pki-exporter"]