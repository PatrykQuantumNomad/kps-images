#!/bin/bash -e

# If there is no current context, get one.
if [[ $(kubectl config current-context 2> /dev/null) == "" && "$SKIP_CLUSTER_CONFIG" != true ]]; then
    # This tries to read environment variables. If not set, it grabs from gcloud
    cluster=${CLOUDSDK_CONTAINER_CLUSTER:-$(gcloud config get-value container/cluster 2> /dev/null)}
    region=${CLOUDSDK_COMPUTE_REGION:-$(gcloud config get-value compute/region 2> /dev/null)}
    zone=${CLOUDSDK_COMPUTE_ZONE:-$(gcloud config get-value compute/zone 2> /dev/null)}
    project=${GCLOUD_PROJECT:-$(gcloud config get-value core/project 2> /dev/null)}
    internal_ip=${USE_INTERNAL_IP:-false}

    function var_usage() {
        cat <<EOF
No cluster is set. To set the cluster (and the region/zone where it is found), set the environment variables
  CLOUDSDK_COMPUTE_REGION=<cluster region> (regional clusters)
  CLOUDSDK_COMPUTE_ZONE=<cluster zone> (zonal clusters)
  CLOUDSDK_CONTAINER_CLUSTER=<cluster name>
  USE_INTERNAL_IP=<true|false> (optional, default is false)
EOF
        exit 1
    }

    [[ -z "$cluster" ]] && var_usage
    [ ! "$zone" -o "$region" ] && var_usage

    get_credentials_command="gcloud container clusters get-credentials --project ${project}"

    if [ "$internal_ip" = true ]; then
        get_credentials_command="$get_credentials_command --internal-ip"
    fi

    if [ -n "$region" ]; then
      echo "Running: $get_credentials_command --region ${region} ${cluster}"
      $get_credentials_command --region ${region} ${cluster}
    else
      echo "Running: $get_credentials_command --zone ${zone} ${cluster}"
      $get_credentials_command --zone ${zone} ${cluster}
    fi
fi

# Set up SSH tunnel if environment variables are provided
if [[ -n "$BASTION_HOST_INSTANCE_NAME" && -n "$BASTION_HOST_ZONE" ]]; then
    echo "Starting SSH tunnel to bastion host"
    gcloud compute ssh "$BASTION_HOST_INSTANCE_NAME" \
        --tunnel-through-iap \
        --zone "$BASTION_HOST_ZONE" \
        -- -NL 127.0.0.1:8888:127.0.0.1:8888 &

    # Wait a few seconds to ensure the tunnel is established
    sleep 10

    export HTTPS_PROXY="http://127.0.0.1:8888"

    if [ "$DEBUG" = true ]; then
      echo "Checking SSH tunnel status"
      pgrep -fl 127.0.0.1:8888

      echo "Testing kubectl config"
      kubectl config view
    fi
fi

# if GCS_PLUGIN_VERSION is set, install the plugin
if [[ -n $GCS_PLUGIN_VERSION ]]; then
  echo "Installing helm GCS plugin version $GCS_PLUGIN_VERSION "
  helm plugin install https://github.com/nouney/helm-gcs --version $GCS_PLUGIN_VERSION
fi

# if DIFF_PLUGIN_VERSION is set, install the plugin
if [[ -n $DIFF_PLUGIN_VERSION ]]; then
  echo "Installing helm DIFF plugin version $DIFF_PLUGIN_VERSION "
  helm plugin install https://github.com/databus23/helm-diff --version $DIFF_PLUGIN_VERSION
fi

# if HELMFILE_VERSION is set, install Helmfile
if [[ -n $HELMFILE_VERSION ]]; then
  echo "Installing Helmfile version $HELMFILE_VERSION "
  curl -SsL https://github.com/helmfile/helmfile/releases/download/$HELMFILE_VERSION/helmfile_linux_amd64 > helmfile
  chmod 700 helmfile
fi

# check if repo values provided then add that repo
if [[ -n $HELM_REPO_NAME && -n $HELM_REPO_URL ]]; then
  echo "Adding chart helm repo $HELM_REPO_URL"
  helm repo add $HELM_REPO_NAME $HELM_REPO_URL
fi

echo "Running: helm repo update"
helm repo list && helm repo update || true

if [ "$DEBUG" = true ]; then
  echo "Running: helm $@"
fi
helm "$@"
