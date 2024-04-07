#!/bin/bash

# Path to your log file
LOG_FILE="/kubert/logfile.log"

# Ensure log file exists to avoid tail errors
touch "$LOG_FILE"

# Tail log file in background
tail -f "$LOG_FILE" &

# Execute the command passed to this script
# "$@" expands to all the parameters passed to the script
exec "$@"
