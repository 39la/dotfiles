variable "operator_fingerprint" {
  description = "Fingerprint of the dedicated OCI Observability Terraform operator API key."
  type        = string
}

variable "operator_private_key_path" {
  description = "Local path to the dedicated OCI Observability Terraform operator private key."
  type        = string
  sensitive   = true
}

variable "operator_private_key_password" {
  description = "Passphrase for the dedicated OCI Observability Terraform operator private key."
  type        = string
  sensitive   = true
}

variable "operator_user_ocid" {
  description = "OCID of the dedicated OCI Observability Terraform operator."
  type        = string
}

variable "region" {
  description = "OCI region hosting the private Streaming pool."
  type        = string
  default     = "ap-osaka-1"
}

variable "tenancy_ocid" {
  description = "OCI tenancy OCID."
  type        = string
  sensitive   = true
}

variable "compartment_ocid" {
  description = "Compartment for Streaming, Connector Hub and IAM-scoped resources."
  type        = string
}

variable "private_subnet_ocid" {
  description = "Existing subnet used by the private OCI Streaming endpoint."
  type        = string
}

variable "private_nsg_ocids" {
  description = "Existing NSGs attached to the private Streaming endpoint."
  type        = list(string)
  default     = []
}

variable "stream_pool_name" {
  description = "OCI Streaming pool name."
  type        = string
  default     = "dotfiles-observability"
}

variable "stream_name" {
  description = "OCI stream name consumed by Alloy."
  type        = string
  default     = "dotfiles-observability-logs"
}




variable "connector_dynamic_group_name" {
  description = "Dynamic group used by Connector Hub to publish into the stream."
  type        = string
  default     = "dotfiles-observability-connectors"
}

variable "source_log_ids" {
  description = "Existing OCI Logging log OCIDs for Audit and enabled Service Logs."
  type        = set(string)
  default     = []
}

variable "apm_compartment_ocid" {
  description = "Observability compartment holding the APM domain."
  type        = string
}
