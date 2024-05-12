terraform {
  required_version = ">=1.6"

  required_providers {
    google = {
      source = "hashicorp/google"
      version = "5.10.0"
    }   
  }
}

# Define variables
variable "project" {
  description = "Google Cloud project ID"
  type        = string
}

variable "region" {
  description = "Google Cloud region"
  type        = string
}

variable "zone" {
  description = "Google Cloud zone"
  type        = string
}

variable "impersonate_service_account" {
  description = "Service account to impersonate"
  type        = string
}

variable "bucket" {
  description = "GCS bucket for Terraform state"
  type        = string
}

variable "environment" {
  description = "The environment for which the Terraform code is being applied"
  type        = string
}

# Configure Google provider
provider "google" {
  project                   = var.project
  region                    = var.region
  zone                      = var.zone
  impersonate_service_account = var.impersonate_service_account
}

# Remote state data for Vault
data "terraform_remote_state" "vault" {
  backend = "gcs"
  config = {
    bucket = var.bucket
    prefix = "gke/security/vault/${var.environment}"
  }
}

# Remote state data for Keycloak
data "terraform_remote_state" "keycloak" {
  backend = "gcs"
  config = {
    bucket = var.bucket
    prefix = "gke/security/keycloak/management/${var.environment}/bootstrap"
  }
}

# Remote state data for KV
data "terraform_remote_state" "kv" {
  backend = "gcs"
  config = {
    bucket = var.bucket
    prefix = "gke/security/vault/${var.environment}/config"
  }
}

# Outputs
output "vault_address" {
  value = data.terraform_remote_state.vault.outputs.vault_internal_ingress_url
}

output "keycloak_client_terraform_path" {
  value = data.terraform_remote_state.keycloak.outputs.kc_kv_terraform_client_path
}

output "kv_path" {
  value = data.terraform_remote_state.kv.outputs.vault_kv_2_path
}
