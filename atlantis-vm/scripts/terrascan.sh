#!/bin/sh

# This script utilizes Terrascan to scan Terraform plan files for Infrastructure as Code (IaC) policy violations. 
# It's intended for CI/CD pipelines, formatting the scan results for easy review and integration into deployment workflows.
#
# Copyright 2023 Translucent Computing Inc.

set -eu

# Initialize message variable
msg=""

# Scan Terraform plan file using Terrascan
scan_code=$(terrascan scan -i tfplan --iac-version v1 -f ${SHOWFILE} -l error > terrascan_output; echo $?)

# Check if Terrascan found any violations (non-zero exit code)
if [ "$scan_code" -ne 0 ]; then
    msg="${msg}##### Terrascan identified IAC policy violations #####"
    msg="${msg}\n\n"    
    if [ -f terrascan_output ]; then
        TERRASCAN_RESULTS=$(cat terrascan_output)
        msg="${msg}#### Terrascan Results:\n$TERRASCAN_RESULTS"
    else
        msg="${msg}Error: Scan results file not found."       
    fi
    msg="${msg}\n"
else
    msg="${msg}No IAC policy violations found."
fi

# print the message
printf "$msg"
# remove the scan output
rm -f terrascan_output
# Ensure the script exits with 0 status code
exit 0
