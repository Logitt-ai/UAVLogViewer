variable "project_id" {
  description = "GCP project ID"
  type        = string
  default     = "cs-poc-xdztnelpqrouas7bt2wxrbo"
}

variable "region" {
  description = "GCP region for Cloud Run and resources"
  type        = string
  default     = "me-west1"
}

variable "domain" {
  description = "Custom domain for the load balancer"
  type        = string
  default     = "uavlogger.logitt.ai"
}

variable "service_name" {
  description = "Cloud Run service name"
  type        = string
  default     = "uavlogger"
}

variable "image" {
  description = "Container image for the Cloud Run service. If null, defaults to gcr.io/{project}/{service}:latest"
  type        = string
  default     = null
}

variable "revision_suffix" {
  description = "Revision suffix for the Cloud Run service (e.g. git short SHA)"
  type        = string
}

# --- DNS (Cloud DNS) ---
variable "dns_managed_zone_name" {
  description = "Name of the Cloud DNS managed zone. If set, creates an A record for var.domain to the LB IP."
  type        = string
  default     = "logitt"
}

# --- IAP (Identity-Aware Proxy) ---
variable "iap_enabled" {
  description = "Enable IAP on load balancer backend service."
  type        = bool
  default     = true
}

variable "iap_allowed_members" {
  description = "Members allowed through IAP (e.g. domain:logitt.ai for all @logitt.ai users)."
  type        = list(string)
  default     = ["domain:logitt.ai"]
}
