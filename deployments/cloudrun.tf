# Cloud Run: single frontend service (UAVLogViewer — static site via nginx)

locals {
  image = coalesce(var.image, "gcr.io/${var.project_id}/${var.service_name}:latest")
}

data "google_project" "project" {
  project_id = var.project_id
}

resource "google_cloud_run_v2_service" "frontend" {
  name     = var.service_name
  location = var.region
  project  = var.project_id

  template {
    revision = "${var.service_name}-${var.revision_suffix}"

    containers {
      image = local.image

      ports {
        container_port = 8080
      }
    }

    scaling {
      min_instance_count = 0
      max_instance_count = 3
    }
  }

  depends_on = [google_project_service.run]
}

# Allow unauthenticated (public) access to Cloud Run
resource "google_cloud_run_v2_service_iam_member" "public" {
  location = google_cloud_run_v2_service.frontend.location
  name     = google_cloud_run_v2_service.frontend.name
  role     = "roles/run.invoker"
  member   = "allUsers"
}

# When IAP is enabled: allow load balancer (default compute SA) to invoke Cloud Run
resource "google_cloud_run_v2_service_iam_member" "lb_invoker" {
  count    = var.iap_enabled ? 1 : 0
  location = google_cloud_run_v2_service.frontend.location
  name     = google_cloud_run_v2_service.frontend.name
  role     = "roles/run.invoker"
  member   = "serviceAccount:${data.google_project.project.number}-compute@developer.gserviceaccount.com"
}
