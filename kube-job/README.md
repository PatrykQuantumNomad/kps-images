# Docker Image for Kubernetes Jobs

This Docker image is specifically crafted for executing Kubernetes jobs that run bash scripts. It's a lightweight image based on Alpine Linux, ensuring minimal overhead and quick deployment times.

## Features

Alpine Base: Utilizes Alpine Linux (version 3.19) for a small footprint and security.
Pre-Installed Tools: Comes with bash, curl, and jq, allowing for a variety of scripting and data processing tasks.
Process Management: Includes tini for proper signal handling and zombie process reaping, crucial for stable and reliable job execution in Kubernetes environments.
Non-Root User: Runs as a non-root user (kubejob) by default, enhancing security and adhering to best practices in containerization.
Usage

This image is intended to be used as a base for Kubernetes jobs that require bash scripting capabilities. The image handles process management and basic scripting needs, allowing you to focus on the specific scripts for your job.
