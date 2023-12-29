#!/bin/sh

# This script utilizes Terrascan to scan Terraform plan files for Infrastructure as Code (IaC) policy violations. 
# It's intended for CI/CD pipelines, formatting the scan results for easy review and integration into deployment workflows.
#
# Copyright 2023 Translucent Computing Inc.

# Scan Terraform plan file using Terrascan
terrascan scan -i tfplan --iac-version v1 -f ${SHOWFILE} -l error > output
exitcode=$?

# Check if Terrascan found any violations (non-zero exit code)
if [ "$exitcode" -ne 0 ]; then
    echo
    echo '- Terrascan identified IAC policy violations:'
    echo
    echo 'Scan Results:'    
    if [ -f output ]; then
        cat output
    else
        echo "Error: Scan results file not found."
    fi
    echo
    echo '```'
    echo '</details>'
    echo '<p><strong>Further atlantis details below:</strong></p>'
    echo '<details>'
    echo
    echo '```diff'
    echo
fi

# Exit with the original exit code from Terrascan
# Document why preserving the exit code is important for CI/CD pipelines
exit $exitcode