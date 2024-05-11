FROM kcov/kcov:latest

# Install jq and curl
RUN apt-get update && \
    apt-get install -y jq curl && \
    rm -rf /var/lib/apt/lists/*