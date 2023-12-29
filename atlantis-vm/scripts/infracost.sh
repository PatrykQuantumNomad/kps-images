#!/bin/sh

# This script uses Infracost to provide a breakdown of infrastructure costs from a Terraform plan. 
# It calculates and formats the changes in monthly costs, outputting the differences alongside
# the original and new costs. The script is designed for use in CI/CD pipelines or as part
# of an automated cost-monitoring system.
#
# Copyright 2023 Translucent Computing Inc.

# Generate a cost breakdown from Terraform plan
infracost breakdown --path=$SHOWFILE \
                    --format=json \
                    --log-level=info \
                    --out-file=$INFRACOST_OUTPUT \
                    --project-name=$REPO_REL_DIR

# Extract cost data from the JSON output using jq
past_total_monthly_cost=$(cat $INFRACOST_OUTPUT | jq -r "(.pastTotalMonthlyCost // 0) | tonumber")
total_monthly_cost=$(cat $INFRACOST_OUTPUT | jq -r "(.totalMonthlyCost // 0) | tonumber")
diff_total_monthly_cost=$(cat $INFRACOST_OUTPUT | jq -r "(.diffTotalMonthlyCost // 0) | tonumber")

currency=$(cat $INFRACOST_OUTPUT | jq -r '.currency | select (.!=null)')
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
    local old=$1
    local new=$2

    local change_symbol="+"
    if [ "$(echo "$new < $old" | bc -l)" = 1 ]; then
    change_symbol=""
    fi

    printf "%s" "$change_symbol"
}

# Function to display the percentage change
percent_display () {
    local old=$1
    local new=$2

    local percent
    local sym

    percent=$(calculate_percentage "$old" "$new")
    sym=$(change_symbol "$old" "$new")

    local s=""
    if [ -n "$percent" ]; then
    s="$(printf "%.0f" "$percent")"
    s=" ($sym$s%%)"
    fi

    printf "%s" "$s"
}

# Function to calculate percentage change
calculate_percentage () {
    local old=$1
    local new=$2

    local percent=""

    # If both old and new costs are greater than 0
    if [ "$(echo "$old > 0" | bc -l)" = 1 ] && [ "$(echo "$new > 0" | bc -l)" = 1 ]; then
    percent="$(echo "scale=6; $new / $old * 100 - 100" | bc)"
    fi

    # If both old and new costs are less than or equal to 0
    if [ "$(echo "$old <= 0" | bc -l)" = 1 ] && [ "$(echo "$new <= 0" | bc -l)" = 1 ]; then
    percent="0"
    fi

    printf "%s" "$percent"
}

# Function to format the cost output
format_cost () {
    cost=$1

    if [ -z "$cost" ] || [ "$cost" = "null" ]; then
    echo "-"
    elif [ "$(echo "$cost < 100" | bc -l)" = 1 ]; then
    printf "$currency%0.2f" "$cost"
    else
    printf "$currency%0.0f" "$cost"
    fi
}

# Calculate the percentage change
percent=$(percent_display "$past_total_monthly_cost" "$total_monthly_cost" | sed "s/%/%%/g")

# Determine if it's an increase or decrease
change_word="increase"
if [ "$(echo "$past_total_monthly_cost > $total_monthly_cost" | bc -l)" = 1 ]; then
    change_word="decrease"
fi

# Format and print the message
msg="##### Infracost estimate #####"
msg="${msg}\n\n"
msg="${msg}Monthly cost will $change_word by $(format_cost $diff_total_monthly_cost)$percent\n"
msg="${msg}\n"
msg="${msg}Previous monthly cost: $(format_cost $past_total_monthly_cost)\n"
msg="${msg}New monthly cost: $(format_cost $total_monthly_cost)\n"
msg="${msg}\n"
msg="${msg}Infracost output:\n"
msg="${msg}\n"
msg="${msg}$(echo "$diff_output" | sed 's/^/    /' | sed "s/%/%%/g")\n"

printf "$msg"