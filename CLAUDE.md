# CLAUDE.md

Personal portfolio site — deployed via GitOps on k3s (Hetzner).

## Access

- **SSH:** `ssh k3s` (root@k3s.<tailnet>.ts.net, Tailscale only; Falkenstein)
- **kubectl:** https://k3s.<tailnet>.ts.net:6443 (Tailscale only)
- **ArgoCD:** https://argocd.<tailnet>.ts.net (Tailscale only)
- **Grafana:** https://grafana.<tailnet>.ts.net (Tailscale only)
- **Site:** https://christian-wallace.com

`<tailnet>` is the tailnet name, shown in the Tailscale admin console and in `k3s/config.yaml`.

## Hard Rule: Infrastructure as Code Only

All changes, infra or not, go on a branch with a PR to main. Never push to main directly and never merge a PR yourself; Christian reviews and merges.

Every infra change goes through code in this repo — never the Hetzner/Cloudflare/UptimeRobot consoles, `hcloud` CLI writes, or `kubectl apply/edit/patch` against the cluster.
- Hetzner + Cloudflare + UptimeRobot: change `terraform/` on a branch and open a PR to main. HCP Terraform (org `christian-wallace`, workspace `christian-wallace-com`, VCS-driven) posts a speculative plan as a PR check; review it, then merge, which auto-applies (CLI apply is rejected). Never push `terraform/` changes straight to main. `terraform plan` locally runs a speculative remote plan. Tokens are sensitive workspace vars (sourced from 1Password); never write them to files or print them. If something already exists outside Terraform, `terraform import` it — don't recreate or hand-edit.
- Kubernetes: change `manifests/` or `k3s/*-values.yaml` on a branch and open a PR to main; ArgoCD syncs once it is merged (ArgoCD manages itself via `app-argocd.yaml`). `k3s/config.yaml` and `terraform/cloud-init.yaml` only apply when a server is created. Read-only `kubectl get/describe/logs` is fine.
- Before merging a new Cloudflare resource type, check the token has its permission (listed on `cloudflare_token` in `terraform/variables.tf`). A plan for a new resource never calls the API, so a missing permission only fails at apply.
- `terraform plan` must show no changes after any infra work; drift means something was done by hand and must be codified or reverted.
- If a manual step is truly unavoidable (e.g. break-glass), codify it in the same session and note why in the commit.

## Docs Style

Christian skims docs, so keep them short.
- Open every section with one or two plain sentences: what it is and why.
- Then short bullets or a table, not paragraphs. One idea per bullet.
- Keep what someone running the site needs (commands, permissions, secret names, steps); cut background and repeats.
- Change write-ups in `docs/changes/`: a one-line summary, what changed, why, rollback. Lessons in `docs/lessons-learned.md`: problem, fix, and a lesson only if it's new.

## Stack

- **Infra-as-code:** Terraform (hcloud + cloudflare + uptimerobot providers) in `terraform/`
- **Kubernetes:** k3s single-node, manifests in `manifests/`
- **Ingress:** Traefik (k3s built-in), TLS via cert-manager + Let's Encrypt, for the public site only
- **Admin UIs:** Grafana and ArgoCD are reachable only over Tailscale, via the Tailscale operator's ingresses in `manifests/tailscale/` (TLS from Tailscale). Operator OAuth client lives in the `operator-oauth` Secret in `tailscale`, sourced from `op://Personal/Tailscale/{Client ID,Client secret}`
- **GitOps:** ArgoCD (auto-sync + self-heal)
- **CI/CD:** GitHub Actions (actions pinned to commit SHAs) — validates HTML (html-validate) and links (lychee), builds the image, fails on fixable HIGH/CRITICAL Trivy findings; on main only, pushes to GHCR, updates image tag + change-cause annotation in `manifests/site/deployment.yaml`, commits back
- **Site:** nginx:alpine (non-root, port 8080), HTML in `site/`
- **Observability:** kube-prometheus-stack in `monitoring` namespace; Grafana at grafana.<tailnet>.ts.net. Alertmanager routes alerts to Discord and pings healthchecks.io every minute from `Watchdog` (dead man's switch); both URLs live in the `alertmanager-discord` Secret, sourced from `op://K3s/alertmanager-discord/{webhook-url,healthchecks-url}`
- **Uptime monitoring:** UptimeRobot HTTP monitor on https://christian-wallace.com, managed as `uptimerobot_monitor.site` in `terraform/main.tf`. Its `assigned_alert_contacts` must list every contact that should be notified; leaving one out removes it. API key is the `uptimerobot_api_key` workspace variable, sourced from `op://K3s/uptimerobot/api-key`
