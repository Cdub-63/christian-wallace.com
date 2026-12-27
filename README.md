# christian-wallace.com

My resume and portfolio site, running on a k3s cluster I run on a Hetzner server. Every change ships through Git: a PR, a merge, then CI and ArgoCD do the rest.

- [Why each tool is here](docs/why-each-tool.md)
- [Lessons learned](docs/lessons-learned.md)
- [Change write-ups](docs/changes/)

## How it fits together

Cloudflare sits in front, k3s on Hetzner runs the site, and Git drives both.

```mermaid
graph TB
    User([User / Browser])
    CF[Cloudflare<br/>DNS + edge cache + rate limit<br/>christian-wallace.com]
    GH[GitHub<br/>Cdub-63/christian-wallace.com]
    Actions[GitHub Actions<br/>Build + Push]
    GHCR[GHCR<br/>ghcr.io/cdub-63/christian-wallace-site]
    HCP[HCP Terraform<br/>state + plan/apply]
    UR[UptimeRobot<br/>external HTTP check]

    subgraph Hetzner ["Hetzner CX33, Falkenstein, DE"]
        subgraph k3s ["k3s Cluster"]
            Traefik[Traefik Ingress<br/>:80 / :443]

            subgraph argocd-ns ["namespace: argocd"]
                ArgoCD[ArgoCD<br/>GitOps Controller]
            end

            subgraph cert-ns ["namespace: cert-manager"]
                CertManager[cert-manager<br/>Let's Encrypt TLS]
            end

            subgraph site-ns ["namespace: default"]
                Site[Site Pod<br/>nginx:alpine + HTML]
            end
        end
    end

    LE[Let's Encrypt<br/>ACME]

    User -->|HTTPS| CF
    CF -->|cache miss only<br/>A record → origin, proxied| Traefik
    Traefik --> Site
    GH -->|push triggers| Actions
    GH -->|push to terraform/| HCP
    HCP -->|auto-apply| Hetzner
    HCP -->|auto-apply| CF
    HCP -->|auto-apply| UR
    UR -->|HTTPS every 5 min| CF
    Actions -->|docker push| GHCR
    GH -->|polls for changes| ArgoCD
    ArgoCD -->|reconcile manifests| Site
    Actions -->|purge cache after deploy| CF
    GHCR -->|pull image| Site
    CertManager <-->|ACME challenge| LE
    CertManager -->|TLS cert| Traefik
```

- **Site changes:** GitHub Actions builds the image, pushes it to GHCR and commits the new tag; ArgoCD rolls it out.
- **Infra changes:** a PR touching `terraform/` gets a plan from HCP Terraform; merging applies it.

## Caching

Cloudflare keeps pages for up to an hour and images for 7 days, so most visits never reach Germany.

| What | Browser | Cloudflare edge | Set in |
| --- | --- | --- | --- |
| Pages, CSS, PDF | Rechecks every time (`max-age=0`) | 1 hour (`s-maxage=3600`) | `default.conf` |
| Images, fonts, scripts | 7 days | 7 days | `default.conf` |
| 404 pages | Not cached | Short default | `default.conf` |

- `cloudflare_ruleset.cache` (Terraform) lets Cloudflare cache HTML and follow the origin's headers.
- The `purge-cache` CI job empties the cache once a deploy is live. It needs secret `CLOUDFLARE_PURGE_TOKEN` and variable `CLOUDFLARE_ZONE_ID`; without them, pages refresh within the hour.
- Changed images get new file names, since browsers keep them 7 days.
- Check a page: `curl -sI https://christian-wallace.com/ | grep -i cf-cache-status` (`HIT` = edge, `MISS`/`EXPIRED` = origin).

## Repository layout

```
christian-wallace.com/
├── Dockerfile          # nginx:alpine image with site/ baked in
├── docs/               # Why each tool, lessons learned, change write-ups
├── terraform/          # Hetzner + Cloudflare + UptimeRobot, applied by HCP Terraform on push
│   ├── main.tf
│   ├── variables.tf
│   ├── outputs.tf
│   ├── cloud-init.yaml     # First-boot bootstrap: k3s, Cilium, ArgoCD, root app
│   ├── ssh_key.pub         # Public key for the server (read by remote runs)
│   └── .terraform.lock.hcl # Pinned provider versions
├── k3s/
│   ├── config.yaml         # Node-level k3s flags (/etc/rancher/k3s/config.yaml), written by cloud-init
│   ├── cilium-values.yaml  # Cilium Helm values, shared by cloud-init and ArgoCD
│   └── argocd-values.yaml  # ArgoCD Helm values, shared by cloud-init and ArgoCD (which manages itself)
├── manifests/          # Kubernetes manifests (ArgoCD-managed)
│   ├── argocd/
│   ├── cert-manager/
│   └── site/
├── site/               # HTML/CSS source for the website
└── .github/workflows/  # GitHub Actions: build + push to GHCR
```

## Tech stack

| Layer | Tool | Job |
|---|---|---|
| DNS and CDN | Cloudflare | DNS, proxy, edge cache, rate limit |
| Infrastructure | Terraform + Hetzner | Server, firewall, DNS and uptime monitor as code |
| Infra GitOps | HCP Terraform | Remote state; plans on PR, applies on merge |
| Kubernetes | k3s | Single-node cluster |
| Ingress | Traefik | Routes HTTPS by hostname |
| Packages | Helm | Installs and upgrades cluster apps |
| TLS | cert-manager + Let's Encrypt | Issues and renews certs |
| GitOps | ArgoCD (app of apps) | Syncs the cluster to `manifests/` |
| CI/CD | GitHub Actions | Checks, builds, scans and ships the image |
| Image | nginx:alpine | Serves `site/`, baked in at build |
| Registry | GHCR | Stores site images |
| CNI | Cilium (eBPF) | Pod networking, NetworkPolicy, replaces kube-proxy |
| Observability | Prometheus + Grafana | Metrics and dashboards (Grafana on a 1Gi PVC) |
| Uptime | UptimeRobot (Terraform) | Checks the site from outside every 5 minutes |
| Alerting | Alertmanager + Discord | Sends cluster alerts to Discord |
| Dead man's switch | healthchecks.io | Alarms if the monitoring itself goes quiet |
