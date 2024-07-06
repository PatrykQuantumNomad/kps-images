# Use a specific tag for Alpine Linux
FROM alpine:3.20.1

# Set user and group based on the security context from values.yaml
RUN addgroup -g 1001 kubertgroup && adduser -u 1001 -G kubertgroup -s /bin/sh -D kubertuser

# Copy the kubert_theme directory to the image
COPY kubert_theme /kubert_theme

# Set the ownership of the kubert_theme directory
RUN chown -R kubertuser:kubertgroup /kubert_theme

# Ensure the filesystem is not read-only to match the containerSecurityContext
RUN chmod -R u+w /kubert_theme

# Set the user to the one created based on the security context
USER kubertuser:kubertgroup

# Ensure the filesystem permissions are set correctly
RUN chmod 755 /kubert_theme

# Default command (can be overridden by the CMD directive in Docker)
CMD ["sh"]
