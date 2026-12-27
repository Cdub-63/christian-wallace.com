# Lessons learned

Real problems hit while building this, each as one line of problem and one line of fix.

## New builds didn't reach the site

- **Problem:** ArgoCD watches Git, not the registry, so new images were never deployed.
- **Fix:** CI commits the new image tag to Git after each build.

## Running nginx as non-root broke it

- **Problem:** port 80 needs root, and a read-only filesystem broke its temp files.
- **Fix:** listen on 8080 and mount writable temp storage for cache and PID files.

## Grafana's password kept resetting

- **Problem:** Helm upgrades reset the admin password.
- **Fix:** password moved to its own Secret, plus a 1Gi PVC so the database survives restarts.

## NetworkPolicy did nothing

- **Problem:** Flannel accepted NetworkPolicy without enforcing it.
- **Fix:** replaced Flannel with Cilium.

## Config in Git didn't take effect

- **Problem:** ArgoCD's own config was applied by hand, so Git changes were ignored for three days.
- **Fix:** ArgoCD manages itself (app of apps).

## The CNI switch broke running pods

- **Problem:** pods kept stale connections after the Cilium move; Prometheus lost the API.
- **Fix:** restarted every workload.

## Some pods were missed in that restart

- **Problem:** four (ArgoCD controller, metrics server, storage provisioner, Traefik) stayed quietly broken for ten days.
- **Fix:** "restart everything, no exceptions" after any network change.

## Installing monitoring crashed the server

- **Problem:** kube-prometheus-stack left 52MB free on the 4GB server.
- **Fix:** moved to 8GB, a one-line Terraform change.

## The bill doubled for no reason

- **Problem:** Hetzner kept older, pricier plans in its US locations ($37 to $73 a month).
- **Fix:** moved to Falkenstein, Germany: $8.99 a month, with Cloudflare offsetting the distance.

## Traefik metrics were never collected

- **Problem:** Traefik exported metrics, but nothing scraped them.
- **Fix:** added a PodMonitor.

## kube-proxy was still routing Services

- **Problem:** `cilium-dbg status` showed `KubeProxyReplacement: False`; kube-proxy still ran ~110 iptables rules.
- **Fix:** turned on `kubeProxyReplacement` with `k8sServiceHost: 127.0.0.1:6443`, rolled it out with kube-proxy as a safety net, then set `disable-kube-proxy: true` and flushed `KUBE-*` rules.
- **Gotcha:** the k3s restart left ArgoCD caching "apiserver not ready" until a hard refresh.

## Certificates depended on things ArgoCD didn't manage

- **Problem:** cert-manager and ClusterIssuers were installed by hand, and sync waves can't order what ArgoCD doesn't own.
- **Fix:** both became Applications (waves `-2` and `-1`), charts pinned (cert-manager `v1.21.1`, kube-prometheus-stack `91.8.1`), and the Application health check turned back on in `k3s/argocd-values.yaml` so waves wait.

## Terraform state lived on one laptop

- **Problem:** state on one Mac went stale after the move; an apply would have made a second server.
- **Fix:** imported the live server (`ignore_changes = [ssh_keys]`) and moved state to HCP Terraform with auto-apply; CLI applies are rejected.

## A rebuilt server would have been empty

- **Problem:** k3s, Cilium, ArgoCD and the Grafana Secret were installed by hand.
- **Fix:** cloud-init now bootstraps it all from this repo; the server has `prevent_destroy` and `user_data` is in `ignore_changes`.

## Grafana kept getting OOMKilled

- **Problem:** 256Mi was nearly used after hours, and the sidecars had no limits.
- **Fix:** 512Mi for Grafana, 128Mi for sidecars, memory request equal to limit; alerts now go to Discord instead of `null`.

## Prometheus ran near its limit

- **Problem:** memory climbs for two hours, then drops after each block write, peaking near 512Mi.
- **Fix:** raised to 1Gi (request equals limit).

## The site had no health checks

- **Problem:** a hung nginx would still get traffic.
- **Fix:** HTTP readiness on `/` (2s initial delay) and a shallow TCP liveness check on 8080.

## A scanner knocked Grafana over

- **Problem:** one IP sent 207 requests in 32 seconds and OOMKilled it.
- **Fix:** Grafana and ArgoCD moved behind Tailscale ingresses; public ingresses removed only after the private URLs worked. HTTPS had to be on in the tailnet's DNS settings first.

## The uptime monitor was managed by hand

- **Problem:** it lived only in UptimeRobot's dashboard, and a resource without `assigned_alert_contacts` would drop the email contact.
- **Fix:** wrote the resource to match the live monitor and adopted it with an `import` block.

## Tailscale on the node took the site down

- **Problem:** Tailscale's iptables rules broke the path to Traefik (Cloudflare 522).
- **Fix:** `--netfilter-mode=off`; then closed 22 and 6443 publicly and limited 80/443 to Cloudflare IPs.

## A failed apply left a tainted resource

- **Problem:** the token lacked Zone Settings Edit, so an apply failed and the tainted resource blocked every plan.
- **Fix:** a `removed` block with `destroy = false`, then a new resource address; also raised SSL to `strict` and min TLS to 1.2.
- **Lesson:** a passing plan doesn't prove the token's permissions.

## A CVE gate, then a merge race

- **Problem:** Trivy failed on a `brotli-libs` CVE, then a second merge rejected the bot's tag commit, so the fix never deployed.
- **Fix:** `apk upgrade --no-cache` in the Dockerfile, and the bot rebases before pushing; checks run on PRs too.

## No rate limit, and the HPA scaled on noise

- **Problem:** 155 requests a second from one IP got through Cloudflare; a 10m CPU request made 5m look like 50%.
- **Fix:** rate limit rule (over 60 requests in 10s blocks for 10s) and a 50m CPU request.
- **Lesson:** test the defenses you think you have.

## Pages crossed the Atlantic, and the token lesson repeated

- **Problem:** HTML was never cached (about 505 ms from the US), and the cache rule apply failed on a missing token permission.
- **Fix:** nginx sets `Cache-Control` through one `map`, `cloudflare_ruleset.cache` caches HTML, and CI purges after deploy. Token permissions are now written on `cloudflare_token`.
- **Gotcha:** a per-location `add_header` in nginx silently drops every server-level header (CSP, HSTS).
- **Lesson:** write the checklist down the second time a lesson repeats.
