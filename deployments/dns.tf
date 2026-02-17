# Cloud DNS: A record for uavlogger.logitt.ai → load balancer IP

data "google_dns_managed_zone" "logitt" {
  count   = var.dns_managed_zone_name != null ? 1 : 0
  name    = var.dns_managed_zone_name
  project = var.project_id
}

resource "google_dns_record_set" "default" {
  count        = var.dns_managed_zone_name != null ? 1 : 0
  name         = "${var.domain}."
  type         = "A"
  ttl          = 300
  managed_zone = data.google_dns_managed_zone.logitt[0].name
  project      = var.project_id
  rrdatas      = [google_compute_global_address.lb_ip.address]
  depends_on   = [google_project_service.dns]
}
