#!/bin/sh

# This script utilizes Terrascan to scan Terraform plan files for Infrastructure as Code (IaC) policy violations. 
# It's intended for CI/CD pipelines, formatting the scan results for easy review and integration into deployment workflows.
#
# Copyright 2023 Translucent Computing Inc.

set -eu

# Scan Terraform plan file using Terrascan
terrascan scan -i tfplan --iac-version v1 -f ${SHOWFILE} -l error > terrascan_output
exitcode=$?

# Check if Terrascan found any violations (non-zero exit code)
if [ "$exitcode" -ne 0 ]; then
    msg = "##### Terrascan identified IAC policy violations #####"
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

printf "$msg"
# Used only for info, exit disabled.
# Exit with the original exit code from Terrascan
#exit $exitcode

rm -f terrascan_output