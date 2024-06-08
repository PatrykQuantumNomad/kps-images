"""
Author: Patryk Golabek
Company: Translucent Computing Inc.
Copyright: 2023 Translucent Computing Inc.

Description:
Script used only by docker and kubernetes health check.
"""
import os
import socket
import sys

import requests
from requests.adapters import HTTPAdapter
from urllib3.util import Retry

# getting the hostname
hostname: str = socket.gethostname()
# getting the IP address
ip_address: str = socket.gethostbyname(hostname)

# Read environment variables
HEALTHCHECK_PORT = os.getenv("PORT", "3000")
HEALTHCHECK_ENDPOINT = "/healthcheck"

# Create health check url
HEALTH_CHECK_URL = f"http://{ip_address}:{HEALTHCHECK_PORT}{HEALTHCHECK_ENDPOINT}"

# configure request session
session = requests.Session()
retry = Retry(total=1, read=1, connect=1, backoff_factor=0, status_forcelist=[500, 502, 504])
adapter = HTTPAdapter(max_retries=retry)
session.mount("http://", adapter)

# Hit the healthcheck endpoint
try:
    response = session.get(
        HEALTH_CHECK_URL,
        timeout=4,
        allow_redirects=False,
        headers={"Content-type": "application/json", "Accept": "text/plain"},
    )
    # If the response was successful, no Exception will be raised
    response.raise_for_status()
except requests.HTTPError as http_err:
    print(f"HTTP error occurred: {http_err}")
    sys.exit(1)
except Exception as err:
    print(f"Other error occurred: {err}")
    sys.exit(1)
else:
    # process JSON
    response_json = response.json()
    status = response_json["status"]
    if status == "Healthy":
        sys.exit(0)
    else:
        print(f"Health not successful. Status: {status}")
        sys.exit(1)
