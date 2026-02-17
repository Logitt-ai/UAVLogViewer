# Identity-Aware Proxy (IAP) for logitt.ai — restrict LB access to allowed members
# Prerequisite: Configure OAuth consent screen and create OAuth 2.0 client ID (Web application) in
# GCP Console > APIs & Services > OAuth consent screen / Credentials, then IAP can use it.

# Enable IAP on the backend service
resource "null_resource" "iap_enable" {
  count = var.iap_enabled ? 1 : 0

  provisioner "local-exec" {
    command = "gcloud iap web enable --resource-type=backend-services --service=${google_compute_backend_service.frontend.name} --project=${var.project_id}"
  }

  depends_on = [
    google_project_service.iap,
    google_compute_backend_service.frontend,
  ]
}

# Grant IAP access to allowed members (e.g. domain:logitt.ai)
resource "google_iap_web_backend_service_iam_binding" "frontend" {
  count = var.iap_enabled ? 1 : 0

  project             = var.project_id
  web_backend_service = google_compute_backend_service.frontend.name
  role                = "roles/iap.httpsResourceAccessor"
  members             = var.iap_allowed_members

  depends_on = [null_resource.iap_enable]
}
