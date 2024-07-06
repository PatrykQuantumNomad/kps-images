# Define build arguments for the image and tag
ARG BASE_IMAGE=alpine
ARG BASE_TAG=3.20.1

# Define build arguments for user and group IDs
ARG USER_ID=1001
ARG GROUP_ID=1000

# Use a specific tag for Alpine Linux
FROM ${BASE_IMAGE}:${BASE_TAG}

# Install tini
RUN apk add --no-cache tini

# Add a specific user and group for security purposes
RUN addgroup -g ${GROUP_ID} kubertgroup && adduser -u ${USER_ID} -G kubertgroup -s /bin/sh -D kubertuser

# Copy the kubert_theme directory to the image and set ownership
COPY --chown=kubertuser:kubertgroup kubert_theme /kubert_theme

# Ensure the filesystem permissions are set correctly
RUN chmod -R 755 /kubert_theme

# Set the user to the one created based on the security context
USER kubertuser:kubertgroup

# Ensure the filesystem permissions are set correctly
RUN chmod 755 /kubert_theme

# Use tini as the entrypoint
ENTRYPOINT ["/sbin/tini", "--"]

# Default command (can be overridden by the CMD directive in Docker)
CMD ["sh"]
