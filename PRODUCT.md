# Product

<!-- impeccable:product-schema 1 -->

## Platform

web

## Users

Primary: recruiters and hiring managers filling Senior and Staff Site Reliability Engineer roles. They arrive from a resume, LinkedIn or an application link, skim in under a minute, and need to judge seniority, scope and whether to reach out.

Secondary: modeling clients and agencies looking to book, and people who met Christian and want to remember or follow him.

## Product Purpose

A personal site for Christian D Wallace, a Chicago-based Senior SRE who is also a model and CrossFit coach. Success means:

1. A hiring contact emails, messages on LinkedIn, or downloads the resume about an SRE role (primary).
2. A modeling booking inquiry arrives by email.
3. Every visitor leaves remembering him and may follow on Instagram.

Coaching and personal-training clients are not a goal of the site.

## Positioning

The site itself runs on infrastructure Christian built and operates: a k3s cluster on Hetzner, deployed through GitOps with ArgoCD, with Terraform, cert-manager and Prometheus monitoring. Few SRE portfolios are their own proof of work. Pairing that with a life outside the terminal (modeling, athletics) is the combination no other candidate can claim.

## Operating Context

- Static HTML and CSS in `site/`, served by nginx:alpine on k3s. No build step or framework.
- CI: html-validate and lychee link checks, Trivy scan, image push to GHCR, image tag committed to `manifests/site/deployment.yaml`; ArgoCD syncs.
- All changes go through a branch and PR; Christian merges.

## Capabilities and Constraints

- Approved for public display: uptime and latency, and deploy info (current image tag or commit and deploy time).
- Not approved for public display: cluster internals such as node count, pod count or region details.
- Any live data must be exposed through code in this repo, not console changes.
- Undecided: whether the personal phone number stays on the Human page.

## Brand Commitments

- Name as shown: Christian D Wallace. Monogram C·W.
- Two sides of the site: Engineering (professional work) and Human (the rest of him).
- Standing preference (chosen 2026-12-16): the category-standard developer portfolio, executed at the craft level of Linear, Stripe and Vercel. Distinction comes from finish and real proof, not an unusual visual world.

## Evidence on Hand

- Engineering facts in `site/engineering.html` and `site/resume.html`: 10 years in networking and cloud platform engineering; Instructure platform of 40 EKS clusters across 8 AWS regions and 433 ArgoCD deployments; Transit Gateway mesh migration (34 TGWs, 9 regions, zero customer-impacting incidents); zero-trust access rollout; security tooling and incident response.
- Homelab write-up: `site/atlas.html`.
- Photos: home page uses `portrait.webp` (4:5 crop of the comp card front) and `comp-profile.webp`; `og-human.jpg` is the Human page link preview (other pages use `og.jpg`). Comp card set on the Human page: `comp-front.webp`, `comp-full.webp`, `comp-physique.webp`, `comp-cardigan.webp`, `comp-profile.webp` (cropped from the December 2026 printed comp card).
- Modeling measurements on `site/human.html`.
- Links: GitHub Cdub-63, LinkedIn, Instagram @itscdub63, email.
- No testimonials, press or client logos exist; do not invent any.

## Product Principles

1. Hiring first: an SRE hiring manager finds seniority, scope and a contact path within 30 seconds on any page.
2. The site is the proof: show real, verifiable signs that it runs on infrastructure Christian operates.
3. One person, not two sites: Engineering and Human read as the same individual.
4. Only real facts: every number and claim comes from the resume or live data.

## Accessibility & Inclusion

WCAG 2.2 AA: text contrast at least 4.5:1, keyboard-reachable navigation with visible focus, descriptive alt text, and respect for reduced-motion preferences.
