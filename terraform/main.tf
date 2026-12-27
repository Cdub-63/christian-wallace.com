terraform {
  cloud {
    organization = "christian-wallace"
    workspaces {
      name = "christian-wallace-com"
    }
  }

  required_providers {
    hcloud = {
      source  = "hetznercloud/hcloud"
      version = "~> 1.49"
    }
    cloudflare = {
      source  = "cloudflare/cloudflare"
      version = "~> 4.0"
    }
    uptimerobot = {
      source  = "uptimerobot/uptimerobot"
      version = "~> 1.12"
    }
  }
}

provider "hcloud" {
  token = var.hcloud_token
}

provider "cloudflare" {
  api_token = var.cloudflare_token
}

provider "uptimerobot" {
  api_key = var.uptimerobot_api_key
}

resource "cloudflare_record" "root" {
  zone_id = var.cloudflare_zone_id
  name    = "@"
  type    = "A"
  content = hcloud_server.k3s.ipv4_address
  ttl     = 1
  proxied = true
}

resource "cloudflare_record" "www" {
  zone_id = var.cloudflare_zone_id
  name    = "www"
  type    = "A"
  content = hcloud_server.k3s.ipv4_address
  ttl     = 1
  proxied = true
}

resource "cloudflare_zone_settings_override" "zone" {
  zone_id = var.cloudflare_zone_id

  settings {
    always_use_https = "on"
    ssl              = "strict"
    min_tls_version  = "1.2"
    tls_1_3          = "on"
    security_level   = "medium"
    browser_check    = "on"
  }
}

# Free plan allows one rule with a fixed 10s period and 10s block. A real page view is under 10 requests.
resource "cloudflare_ruleset" "rate_limit" {
  zone_id     = var.cloudflare_zone_id
  name        = "Per-IP rate limit"
  description = "Blocks a single IP flooding the origin"
  kind        = "zone"
  phase       = "http_ratelimit"

  rules {
    action      = "block"
    expression  = "(http.request.uri.path contains \"/\")"
    description = "60 requests per 10s per IP"
    enabled     = true

    ratelimit {
      characteristics     = ["cf.colo.id", "ip.src"]
      period              = 10
      requests_per_period = 60
      mitigation_timeout  = 10
    }
  }
}

# Cloudflare does not cache HTML by default, so every page view went to the server in Germany.
# This lets the edge cache everything on the site, for as long as the origin's Cache-Control
# allows (s-maxage=3600 for pages in default.conf; error pages and no-cache responses stay uncached).
# CI purges the cache after each deploy (purge-cache job in .github/workflows/build-push.yml).
resource "cloudflare_ruleset" "cache" {
  zone_id     = var.cloudflare_zone_id
  name        = "Cache pages at the edge"
  description = "Caches HTML too, following the origin's Cache-Control"
  kind        = "zone"
  phase       = "http_request_cache_settings"

  rules {
    action      = "set_cache_settings"
    expression  = "(http.host in {\"christian-wallace.com\" \"www.christian-wallace.com\"})"
    description = "Cache the site, respecting origin headers"
    enabled     = true

    action_parameters {
      cache = true

      edge_ttl {
        mode = "respect_origin"
      }

      browser_ttl {
        mode = "respect_origin"
      }
    }
  }
}

resource "hcloud_ssh_key" "default" {
  name       = "christian-mac"
  public_key = file("${path.module}/ssh_key.pub")
}

data "cloudflare_ip_ranges" "cloudflare" {}

# SSH and the k8s API are reachable only over Tailscale; web traffic only via Cloudflare's proxy
resource "hcloud_firewall" "k3s" {
  name = "k3s-firewall"

  rule {
    direction  = "in"
    protocol   = "tcp"
    port       = "80"
    source_ips = concat(data.cloudflare_ip_ranges.cloudflare.ipv4_cidr_blocks, data.cloudflare_ip_ranges.cloudflare.ipv6_cidr_blocks)
  }

  rule {
    direction  = "in"
    protocol   = "tcp"
    port       = "443"
    source_ips = concat(data.cloudflare_ip_ranges.cloudflare.ipv4_cidr_blocks, data.cloudflare_ip_ranges.cloudflare.ipv6_cidr_blocks)
  }

  # Lets Tailscale peers connect directly instead of through a DERP relay
  rule {
    direction  = "in"
    protocol   = "udp"
    port       = "41641"
    source_ips = ["0.0.0.0/0", "::/0"]
  }
}

resource "hcloud_server" "k3s" {
  name         = "k3s-node-1"
  image        = "ubuntu-24.04"
  server_type  = "cx33"
  location     = "fsn1"
  ssh_keys     = [hcloud_ssh_key.default.id]
  firewall_ids = [hcloud_firewall.k3s.id]
  user_data    = file("${path.module}/cloud-init.yaml")

  labels = {
    role = "k3s-control-plane"
  }

  # Pushes auto-apply, so a bad commit must not be able to delete the server.
  # To rebuild on purpose: remove prevent_destroy in one commit, then replace.
  # user_data only runs at creation; ignoring it stops bootstrap edits from forcing a rebuild.
  # Hetzner's API doesn't return ssh_keys, so any import shows a forced replacement.
  lifecycle {
    prevent_destroy = true
    ignore_changes  = [ssh_keys, user_data]
  }
}

import {
  to = uptimerobot_monitor.site
  id = "803335422"
}

resource "uptimerobot_monitor" "site" {
  name                        = "christian-wallace.com"
  type                        = "HTTP"
  url                         = "https://christian-wallace.com"
  interval                    = 300
  timeout                     = 30
  http_method_type            = "HEAD"
  follow_redirections         = true
  success_http_response_codes = ["2xx", "3xx"]

  region_data = {
    regions = ["na"]
  }

  assigned_alert_contacts = [
    {
      alert_contact_id = "8540612"
      threshold        = 0
      recurrence       = 0
    }
  ]
}

import {
  to = uptimerobot_psp.status
  id = "1201306"
}

# Public status page; the site footer reads uptime and response time from its JSON. Imported: the free plan allows one page.
resource "uptimerobot_psp" "status" {
  name        = "christian-wallace.com"
  monitor_ids = [tonumber(uptimerobot_monitor.site.id)]

  custom_settings = {
    features = {
      enable_details_page = true
    }
  }
}
