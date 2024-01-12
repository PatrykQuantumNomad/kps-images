#!/bin/sh

# This script uses Infracost to provide a breakdown of infrastructure costs from a Terraform plan. 
# It calculates and formats the changes in monthly costs, outputting the differences alongside
# the original and new costs. The script is designed for use in CI/CD pipelines or as part
# of an automated cost-monitoring system.
#
# Copyright 2023 Translucent Computing Inc.

set -eu

# Generate a cost breakdown from Terraform plan
infracost breakdown --path="$SHOWFILE" \
                    --format=json \
                    --log-level=info \
                    --out-file="$INFRACOST_OUTPUT" \
                    --project-name="$REPO_REL_DIR"

# Extract cost data from the JSON output using jq
past_total_monthly_cost=$(jq -r "(.pastTotalMonthlyCost // 0) | tonumber" < "$INFRACOST_OUTPUT")
total_monthly_cost=$(jq -r "(.totalMonthlyCost // 0) | tonumber" < "$INFRACOST_OUTPUT")
diff_total_monthly_cost=$(jq -r "(.diffTotalMonthlyCost // 0) | tonumber" < "$INFRACOST_OUTPUT")

currency=$(jq -r '.currency | select(. != null)' < "$INFRACOST_OUTPUT")
if [ "$currency" = "" ] || [ "$currency" = "USD" ]; then
    currency="$"
elif [ "$currency" = "EUR" ]; then
    currency="€"
elif [ "$currency" = "GBP" ]; then
    currency="£"
else
    currency="$currency " # Space is needed so output is "INR 123"
fi

# Run infracost output to get the diff output
diff_output=$(infracost output --no-color --format diff --show-skipped --path=$INFRACOST_OUTPUT)

# Function to determine the change symbol
change_symbol () {
    old_change_symbol=$1
    new_change_symbol=$2

    change_symbol_result="+"
    if [ "$(echo "$new_change_symbol < $old_change_symbol" | bc -l)" = 1 ]; then
        change_symbol_result=""
    fi

    printf "%s" "$change_symbol_result"
}

# Function to display the percentage change
percent_display () {
    old_percent_display=$1
    new_percent_display=$2

    percent_display_result=""
    sym_percent_display=""

    percent_display_result=$(calculate_percentage "$old_percent_display" "$new_percent_display")
    sym_percent_display=$(change_symbol "$old_percent_display" "$new_percent_display")

    s_percent_display=""
    if [ -n "$percent_display_result" ]; then
        s_percent_display="$(printf "%.0f" "$percent_display_result")"
        s_percent_display=" ($sym_percent_display$s_percent_display%%)"
    fi

    printf "%s" "$s_percent_display"
}

# Function to calculate percentage change
calculate_percentage () {
    old_calculate_percentage=$1
    new_calculate_percentage=$2

    percent_calculate_percentage=""

    if [ "$(echo "$old_calculate_percentage > 0" | bc -l)" = 1 ] && [ "$(echo "$new_calculate_percentage > 0" | bc -l)" = 1 ]; then
        percent_calculate_percentage="$(echo "scale=6; $new_calculate_percentage / $old_calculate_percentage * 100 - 100" | bc)"
    fi

    if [ "$(echo "$old_calculate_percentage <= 0" | bc -l)" = 1 ] && [ "$(echo "$new_calculate_percentage <= 0" | bc -l)" = 1 ]; then
        percent_calculate_percentage="0"
    fi

    printf "%s" "$percent_calculate_percentage"
}

# Function to format the cost output
format_cost () {
    cost_format_cost=$1

    if [ -z "$cost_format_cost" ] || [ "$cost_format_cost" = "null" ]; then
        echo "-"
    elif [ "$(echo "$cost_format_cost < 100" | bc -l)" = 1 ]; then
        printf "$currency%0.2f" "$cost_format_cost"
    else
        printf "$currency%0.0f" "$cost_format_cost"
    fi
}

# Calculate the percentage change
percent=$(percent_display "$past_total_monthly_cost" "$total_monthly_cost" | sed "s/%/%%/g")
change_word="increase"
if [ "$(echo "$past_total_monthly_cost > $total_monthly_cost" | bc -l)" = 1 ]; then
    change_word="decrease"
fi

# Format and print the message
msg="##### Infracost estimate #####"
msg="${msg}\n\n"
msg="${msg}Monthly cost will $change_word by $(format_cost "$diff_total_monthly_cost")$percent\n"
msg="${msg}\n"
msg="${msg}Previous monthly cost: $(format_cost "$past_total_monthly_cost")\n"
msg="${msg}New monthly cost: $(format_cost "$total_monthly_cost")\n"
msg="${msg}\n"
msg="${msg}Infracost output:\n"
msg="${msg}\n"
diff_output=$(infracost output --no-color --format diff --show-skipped --path="$INFRACOST_OUTPUT")
msg="${msg}$(echo "$diff_output" | sed 's/^/    /' | sed "s/%/%%/g")\n"

printf "$msg"