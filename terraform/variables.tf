variable "hcloud_token" {
  description = "Hetzner Cloud API token"
  sensitive   = true
}

variable "cloudflare_token" {
  description = "Cloudflare API token. Zone permissions: DNS Edit, Zone Settings Edit, Zone WAF Edit, Cache Rules Edit"
  sensitive   = true
}

variable "cloudflare_zone_id" {
  description = "Cloudflare Zone ID for christian-wallace.com"
}

variable "uptimerobot_api_key" {
  description = "UptimeRobot main API key"
  sensitive   = true
}
