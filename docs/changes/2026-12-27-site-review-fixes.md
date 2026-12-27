# Site review fixes (Dec 27, 2026)

## Executive summary

An outside review of the live site (as a recruiter and as a casting director) found five things to fix. This PR fixes all five:

1. **Resume degree** now reads B.S. Computer Information Systems, which is the actual degree.
2. **Speed:** pages are now cached at Cloudflare's edge, so most visitors (and the UptimeRobot probe behind the footer's "ms avg response") get the page from a nearby Cloudflare data center instead of the server in Germany. CI empties that cache after each deploy so a new build shows up right away.
3. **Human page link preview** now shows the comp card cover photo, with "Model · CrossFit coach · Personal trainer · Chicago", instead of the engineering image.
4. **Home page photos** are the new comp card look and sharp on phones: the hero is a 900 px crop of the comp card front, and "Outside the terminal" uses the over-the-shoulder tank photo from the card.
5. **Human page layout:** on desktop the big comp card photo now runs the full height of the photo and stats beside it, with no gap.

Nothing changes until this PR is merged. Two optional follow-ups are yours (see "Your steps").

## 1. Resume degree

`site/resume.html`, Education: "B.S. Computer Science" → "B.S. Computer Information Systems". No other page names the degree.

## 2. Caching: why the footer said 505 ms

**The mental model.** Think of Cloudflare as a chain of local warehouses and the Hetzner server in Falkenstein as the factory. Images and scripts were already stocked in the warehouses, but HTML pages were not: Cloudflare's default is "never stock HTML", so every page request crossed the Atlantic to the factory and back. UptimeRobot checks the home page from North America every 5 minutes, so its average (the footer number) was mostly that round trip.

**The fix has three parts that work together:**

| Part | Where | What it does |
| --- | --- | --- |
| Origin says what's cacheable | `default.conf` | nginx sends `Cache-Control: public, max-age=0, must-revalidate, s-maxage=3600` on pages, CSS and the PDF, and `public, max-age=604800` (7 days) on images, fonts and scripts. |
| Edge is allowed to cache HTML | `terraform/main.tf`, `cloudflare_ruleset.cache` | A Cloudflare Cache Rule marks the whole site as cacheable and tells Cloudflare to follow the origin's headers ("respect origin") for both edge and browser lifetimes. |
| New builds show up at once | `.github/workflows/build-push.yml`, `purge-cache` job | After a deploy, CI waits until the cluster serves the new build, then empties Cloudflare's cache. |

**Reading the page header.** `max-age=0, must-revalidate` is for browsers: always check back (a cheap 304 "not modified" from the nearest Cloudflare data center). `s-maxage=3600` is only for shared caches like Cloudflare: keep a copy up to an hour. So browsers never show a stale page after a deploy, and the edge does the heavy lifting.

**An nginx gotcha this avoids.** nginx's `add_header` inheritance is all or nothing: if a `location` block has even one `add_header`, it silently drops every `add_header` from the `server` block (CSP, HSTS, X-Frame-Options...). So instead of adding headers per location, a `map` picks the Cache-Control value from the file extension and one server-level `add_header` sends it. The old `expires` lines were removed because they also wrote a Cache-Control header and would have doubled it. Tested locally with `nginx -t` and `curl -I` against every file type: security headers still on every response, Cache-Control as in the table, 404 pages get no cache header (so Cloudflare doesn't keep error pages for an hour).

**Why the order of rollout is safe.** On merge, HCP Terraform applies the Cache Rule within a minute or two, but the old nginx still sends `Cache-Control: no-cache` on pages, which Cloudflare honors as "don't cache". Caching only starts once the new image is live. No window where old pages get stuck.

**How the purge job knows the deploy is live.** The footer contains `build <short sha>`. The job requests `https://christian-wallace.com/?deploy=<sha>`; the query string is part of Cloudflare's cache key, so that request always goes to the cluster. Once the new SHA shows up (ArgoCD usually syncs within a few minutes), it calls Cloudflare's purge API. If the SHA never shows up within 15 minutes, it purges anyway and leaves a warning. If the token isn't set yet, the job just prints a notice and passes, and pages refresh on their own within the hour.

**Expect the footer number to drop gradually.** It's UptimeRobot's rolling average, so old slow checks age out over the next days.

## 3. Human page link preview

`site/images/og-human.jpg` (1200 x 630, same layout and colors as `og.jpg`) is built from the comp card front. `site/human.html` points `og:image` and `og:image:alt` at it. Other pages keep `og.jpg`. Link previews are cached by each app (iMessage, LinkedIn, Slack), so a link already shared somewhere may keep the old image; LinkedIn's Post Inspector can force a refresh.

## 4. Home page photos

| Spot | Before | After |
| --- | --- | --- |
| Hero portrait | `headshot.webp`, 300 x 400 (black overcoat) | `portrait.webp`, 900 x 1125, 4:5 crop of the comp card front (chin-on-fist) |
| Outside the terminal | `model-street.jpg`, 359 x 553 | `comp-profile.webp`, 726 x 954 (black tank, over the shoulder; already on the Human page) |

The hero shows at up to 360 px wide, so a phone with a 3x screen needs about 1000 px of image to look sharp; 300 px was why it looked soft. `headshot.webp` and `model-street.jpg` are no longer used anywhere and were removed (still in Git history). Want different photos? Any of the comp card shots can be swapped in by changing the `src` in `site/index.html`.

## 5. Human page layout

The lead photo spans two grid rows (the full-length photo and the stats). Before, it kept its own aspect ratio, so it was shorter than those two rows together. Now the figure stretches to the rows' height and the image is positioned absolutely inside it with `object-fit: cover`, so the right column alone sets the height and the photo fills it (trimming a little from the sides, kept centered on the face). On phones (640 px and under) it goes back to its natural shape.

## Your steps (optional, after merge)

1. **Turn on the purge** (recommended). In the Cloudflare dashboard, create an API token with only *Zone → Cache Purge → Purge* for christian-wallace.com. In GitHub repo settings, add it as the secret `CLOUDFLARE_PURGE_TOKEN`, and add the zone ID (the same value as the `cloudflare_zone_id` Terraform variable) as the repository variable `CLOUDFLARE_ZONE_ID`. Until then, pages update within an hour of a deploy.
2. **If the HCP Terraform apply fails** on `cloudflare_ruleset.cache` with an authorization error, the Terraform Cloudflare token needs one more permission: *Zone → Cache Rules → Edit*. Add it to that token in the Cloudflare dashboard, then re-run the apply in HCP Terraform. (If it fails because a cache ruleset already exists, it was made by hand earlier and needs a `terraform import`.)

## Rollback

`git revert` the merge commit. CI ships the previous site and nginx config; HCP Terraform removes the Cache Rule.
