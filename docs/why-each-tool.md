# Why each tool is here

Each tool replaces a manual chore. One line on what it saves, one on what life looks like without it.

- **Terraform:** server, firewall and SSH key are code. Without it, console clicks with no record.
- **Cloudflare DNS as code:** the A record follows the server automatically. Without it, a rebuild means fixing DNS by hand.
- **cert-manager:** one annotation (`cert-manager.io/cluster-issuer: letsencrypt-prod`) issues and renews TLS. Without it, manual certs every 90 days.
- **Traefik:** routes everything on `:443` by hostname. Without it, a public port per service.
- **Helm:** tracks chart versions and overrides; `helm rollback` undoes a bad upgrade. Without it, applying 1,000-line YAML blind.
- **HCP Terraform:** shared, locked state; plans on PR, applies on merge. Without it, state on one laptop.
- **ArgoCD:** syncs the cluster to Git; rollback is `git revert`. Without it, `kubectl apply` from a laptop.
- **HPA and PDB:** at least 2 replicas (up to 3), only one evicted at a time, so one crash doesn't take the site down. Limit: both pods share one node, so a node failure still does (and a drain stalls).
- **Alertmanager routing:** warnings and criticals go to Discord. Without it, Grafana was OOMKilled about 30 times in a week unnoticed.
- **Dead man's switch:** the always-firing `Watchdog` alert pings healthchecks.io every minute; silence raises the alarm. Layers: UptimeRobot (outside), Alertmanager (inside), healthchecks.io (the monitoring itself).
- **UptimeRobot as code:** the monitor is reviewed in PRs and `terraform plan` catches UI edits. Without it, settings live only in a dashboard.
- **Docker + GitHub Actions:** HTML is baked into an image and pushed to GHCR on every merge. Without it, a 600-line ConfigMap.
