# Load balancer for uavlogger.logitt.ai — single service, no path routing

# Static IP for the load balancer (point uavlogger.logitt.ai DNS here)
resource "google_compute_global_address" "lb_ip" {
  name    = "uavlogger-lb-ip"
  project = var.project_id
}

# Serverless NEG → Cloud Run service
resource "google_compute_region_network_endpoint_group" "frontend_neg" {
  name                  = "uavlogger-neg"
  network_endpoint_type = "SERVERLESS"
  region                = var.region
  project               = var.project_id

  cloud_run {
    service = google_cloud_run_v2_service.frontend.name
  }

  depends_on = [google_project_service.compute]
}

# Backend service
resource "google_compute_backend_service" "frontend" {
  name        = "uavlogger-backend"
  project     = var.project_id
  protocol    = "HTTPS"
  timeout_sec = 30

  backend {
    group = google_compute_region_network_endpoint_group.frontend_neg.id
  }
}

# URL map: default → frontend (single service, no path routing)
resource "google_compute_url_map" "default" {
  name    = "uavlogger-url-map"
  project = var.project_id

  default_service = google_compute_backend_service.frontend.id
}

# Managed SSL certificate for uavlogger.logitt.ai (provisioning can take 15-60 min)
resource "google_compute_managed_ssl_certificate" "default" {
  name    = "uavlogger-cert"
  project = var.project_id

  managed {
    domains = [var.domain]
  }
}

# HTTPS proxy
resource "google_compute_target_https_proxy" "default" {
  name             = "uavlogger-https-proxy"
  project          = var.project_id
  url_map          = google_compute_url_map.default.id
  ssl_certificates = [google_compute_managed_ssl_certificate.default.id]
}

# Global forwarding rule: static IP → HTTPS proxy
resource "google_compute_global_forwarding_rule" "https" {
  name                  = "uavlogger-https-rule"
  project               = var.project_id
  target                = google_compute_target_https_proxy.default.id
  ip_address            = google_compute_global_address.lb_ip.id
  port_range            = "443"
  load_balancing_scheme = "EXTERNAL"
}

# HTTP-to-HTTPS redirect
resource "google_compute_url_map" "http_redirect" {
  name    = "uavlogger-http-redirect"
  project = var.project_id

  default_url_redirect {
    https_redirect         = true
    redirect_response_code = "MOVED_PERMANENTLY_DEFAULT"
    strip_query            = false
  }
}

resource "google_compute_target_http_proxy" "http_redirect" {
  name    = "uavlogger-http-redirect-proxy"
  project = var.project_id
  url_map = google_compute_url_map.http_redirect.id
}

resource "google_compute_global_forwarding_rule" "http" {
  name                  = "uavlogger-http-rule"
  project               = var.project_id
  target                = google_compute_target_http_proxy.http_redirect.id
  ip_address            = google_compute_global_address.lb_ip.id
  port_range            = "80"
  load_balancing_scheme = "EXTERNAL"
}
