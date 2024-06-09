# [Helm](https://docs.helm.sh/) tool builder

## Using this builder with Google Container Engine

For most use, kubectl will need to be configured to point to a specific GKE
cluster. You can configure the cluster by setting environment variables.

    # Set region for regional GKE clusters or Zone for Zonal clusters
    CLOUDSDK_COMPUTE_REGION=<your cluster's region>
    or
    CLOUDSDK_COMPUTE_ZONE=<your cluster's zone>

    # Name of GKE cluster
    CLOUDSDK_CONTAINER_CLUSTER=<your cluster's name>

    # (Optional) Project of GKE Cluster, only if you want helm to authenticate
    # to a GKE cluster in another project (requires IAM Service Accounts are properly setup)
    GCLOUD_PROJECT=<destination cluster's GCP project>

    # (Optional) Use internal IP to connect to GKE cluster
    USE_INTERNAL_IP=true

Setting the environment variables above will cause this step's `entrypoint` to
first run a command to fetch cluster credentials as follows.

    gcloud container clusters get-credentials --zone "$CLOUDSDK_COMPUTE_ZONE" "$CLOUDSDK_CONTAINER_CLUSTER"

If `USE_INTERNAL_IP=true` is set, the command will be:

    gcloud container clusters get-credentials --zone "$CLOUDSDK_COMPUTE_ZONE" --internal-ip "$CLOUDSDK_CONTAINER_CLUSTER"

Then, `kubectl` and consequently `helm` will have the configuration needed to talk to your GKE cluster.

## Configuration

The following options are configurable via environment variables passed to the build step in the `env` parameter:

| Option               | Description                                                                 |
| -------------------- | --------------------------------------------------------------------------- |
| DIFF_PLUGIN_VERSION  | [Diff plugin](https://github.com/databus23/helm-diff) version to install, optional |
| GCS_PLUGIN_VERSION   | [GCS plugin](https://github.com/nouney/helm-gcs) version to install, optional |
| HELM_REPO_NAME       | External Helm repository name, optional                                      |
| HELM_REPO_URL        | External Helm repo URL, optional                                             |
| HELMFILE_VERSION     | [Helmfile](https://github.com/roboll/helmfile) version to install, optional (if using helm v3, please use the helmfile builder) |
| SKIP_CLUSTER_CONFIG  | If true, doesn't check or fetch GKE cluster config/creds, optional           |
