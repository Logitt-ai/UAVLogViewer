output "service_url" {
  description = "Cloud Run service URL (direct)"
  value       = google_cloud_run_v2_service.frontend.uri
}

output "lb_ip" {
  description = "Load balancer static IP — point uavlogger.logitt.ai (A record) to this address"
  value       = google_compute_global_address.lb_ip.address
}

output "domain" {
  description = "Custom domain for the load balancer (HTTPS)"
  value       = "https://${var.domain}"
}
